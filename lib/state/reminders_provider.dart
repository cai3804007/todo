import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/reminder_repository.dart';
import '../data/sync_service.dart';
import '../models/app_settings.dart';
import '../models/preset_reminders.dart';
import '../models/reminder.dart';
import '../services/desktop_service.dart';
import '../services/notification_service.dart';
import '../services/scheduler.dart';

class AppState {
  AppState({
    required this.reminders,
    required this.settings,
    this.loaded = false,
  });

  final List<Reminder> reminders;
  final AppSettings settings;
  final bool loaded;

  AppState copyWith({
    List<Reminder>? reminders,
    AppSettings? settings,
    bool? loaded,
  }) {
    return AppState(
      reminders: reminders ?? this.reminders,
      settings: settings ?? this.settings,
      loaded: loaded ?? this.loaded,
    );
  }
}

final schedulerProvider = Provider<Scheduler>((ref) {
  return Scheduler(NotificationService.instance);
});

final repositoryProvider = Provider<ReminderRepository>((ref) {
  final useICloud = !kIsWeb && (Platform.isIOS || Platform.isMacOS);
  return ReminderRepository(
    syncService: useICloud
        ? ICloudSyncService(containerId: kICloudContainerId)
        : NoopSyncService(),
  );
});

final appStateProvider =
    NotifierProvider<RemindersNotifier, AppState>(RemindersNotifier.new);

class RemindersNotifier extends Notifier<AppState> {
  late final ReminderRepository _repo;
  late final Scheduler _scheduler;
  final _uuid = const Uuid();

  Scheduler get scheduler => _scheduler;

  @override
  AppState build() {
    _repo = ref.read(repositoryProvider);
    _scheduler = ref.read(schedulerProvider);
    return AppState(reminders: [], settings: AppSettings());
  }

  Future<void> init() async {
    await NotificationService.instance.init();
    await NotificationService.instance.requestPermissions();
    final data = await _repo.load();
    state = AppState(
      reminders: data.reminders,
      settings: data.settings,
      loaded: true,
    );
    await DesktopService.instance.applyCloseToTray(data.settings.closeToTray);
    await DesktopService.instance
        .applyLaunchAtStartup(data.settings.launchAtStartup);
    await _applyAndPersist(persist: false);
  }

  Future<void> _applyAndPersist({bool persist = true}) async {
    await _scheduler.reschedule(state.reminders, state.settings);
    if (persist) {
      await _repo.save(state.reminders, state.settings);
    }
  }

  Future<void> addReminder(Reminder reminder) async {
    state = state.copyWith(reminders: [...state.reminders, reminder]);
    await _applyAndPersist();
  }

  Future<void> addPreset(PresetReminder preset) async {
    await addReminder(preset.toReminder());
  }

  Reminder newBlankReminder() => Reminder(id: _uuid.v4(), title: '新提醒');

  Future<void> updateReminder(Reminder updated) async {
    final list =
        state.reminders.map((r) => r.id == updated.id ? updated : r).toList();
    state = state.copyWith(reminders: list);
    await _applyAndPersist();
  }

  Future<void> toggleReminder(String id, bool enabled) async {
    final list = state.reminders
        .map((r) => r.id == id ? r.copyWith(enabled: enabled) : r)
        .toList();
    state = state.copyWith(reminders: list);
    await _applyAndPersist();
  }

  Future<void> deleteReminder(String id) async {
    final list = state.reminders.where((r) => r.id != id).toList();
    state = state.copyWith(reminders: list);
    await _applyAndPersist();
  }

  Future<void> updateSettings(AppSettings settings) async {
    final prev = state.settings;
    state = state.copyWith(settings: settings);
    if (settings.closeToTray != prev.closeToTray) {
      await DesktopService.instance.applyCloseToTray(settings.closeToTray);
    }
    if (settings.launchAtStartup != prev.launchAtStartup) {
      await DesktopService.instance
          .applyLaunchAtStartup(settings.launchAtStartup);
    }
    await _applyAndPersist();
  }

  DateTime? nextFireTime(Reminder reminder) =>
      _scheduler.nextFireTime(reminder, state.settings);
}
