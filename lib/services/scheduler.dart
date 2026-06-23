import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/reminder.dart';
import 'notification_service.dart';

/// 计算提醒触发时间并排程通知。
///
/// iOS/Android/macOS 走系统排程（即使 App 退到后台也能触发）；
/// Windows/Linux 无系统定时能力，用前台 Timer 在 App 运行时兜底。
class Scheduler {
  Scheduler(this._notifications);

  final NotificationService _notifications;
  Timer? _ticker;
  final Map<String, DateTime> _lastFiredForeground = {};

  /// iOS 单 App 最多 64 条挂起通知，留出余量。
  static const int _maxScheduled = 58;

  bool get _usesForegroundTicker => !kIsWeb && Platform.isLinux;

  /// 计算单条提醒在某天的所有触发「分钟数」列表。
  List<int> _minutesOfDay(Reminder r) {
    if (r.type == ReminderType.fixedTimes) {
      final list = List<int>.from(r.fixedTimes)..sort();
      return list;
    }
    // 间隔型：在生效时段内按间隔铺开。
    final result = <int>[];
    final step = r.intervalMinutes <= 0 ? 60 : r.intervalMinutes;
    for (int m = r.activeStartMinutes; m <= r.activeEndMinutes; m += step) {
      result.add(m);
    }
    return result;
  }

  bool _inDnd(DateTime time, AppSettings settings) {
    if (!settings.dndEnabled) return false;
    final minutes = time.hour * 60 + time.minute;
    final start = settings.dndStartMinutes;
    final end = settings.dndEndMinutes;
    if (start == end) return false;
    if (start < end) {
      return minutes >= start && minutes < end;
    }
    // 跨午夜，如 22:00 - 07:00。
    return minutes >= start || minutes < end;
  }

  /// 计算某条提醒从 [from] 起接下来的若干次触发时间。
  List<DateTime> nextOccurrences(
    Reminder reminder,
    AppSettings settings, {
    DateTime? from,
    int count = 20,
    int maxDaysAhead = 14,
  }) {
    final now = from ?? DateTime.now();
    final result = <DateTime>[];

    for (int dayOffset = 0;
        dayOffset <= maxDaysAhead && result.length < count;
        dayOffset++) {
      final day = DateTime(now.year, now.month, now.day)
          .add(Duration(days: dayOffset));
      if (!reminder.activeDays.contains(day.weekday)) continue;

      for (final minute in _minutesOfDay(reminder)) {
        final t = DateTime(day.year, day.month, day.day, minute ~/ 60,
            minute % 60);
        if (!t.isAfter(now)) continue;
        if (_inDnd(t, settings)) continue;
        result.add(t);
        if (result.length >= count) break;
      }
    }
    result.sort();
    return result;
  }

  /// 单条提醒的下一次触发时间，用于列表展示。
  DateTime? nextFireTime(Reminder reminder, AppSettings settings) {
    if (!reminder.enabled || !settings.globalEnabled) return null;
    final list = nextOccurrences(reminder, settings, count: 1);
    return list.isEmpty ? null : list.first;
  }

  /// 重新排程所有提醒。
  Future<void> reschedule(
    List<Reminder> reminders,
    AppSettings settings,
  ) async {
    await _notifications.cancelAll();
    _ticker?.cancel();
    _ticker = null;
    _lastFiredForeground.clear();

    if (!settings.globalEnabled) return;

    final active = reminders.where((r) => r.enabled).toList();
    if (active.isEmpty) return;

    if (_usesForegroundTicker) {
      _startForegroundTicker(reminders, settings);
      return;
    }

    // 汇总所有提醒的近期触发点，按时间排序后截断到上限。
    final events = <({DateTime time, Reminder reminder})>[];
    for (final r in active) {
      for (final t in nextOccurrences(r, settings, count: 20)) {
        events.add((time: t, reminder: r));
      }
    }
    events.sort((a, b) => a.time.compareTo(b.time));

    final limited = events.take(_maxScheduled).toList();
    for (var i = 0; i < limited.length; i++) {
      final e = limited[i];
      await _notifications.schedule(
        id: i + 1,
        title: '${e.reminder.emoji} ${e.reminder.title}',
        body: _bodyFor(e.reminder),
        time: e.time,
        sound: e.reminder.soundEnabled,
      );
    }
  }

  void _startForegroundTicker(List<Reminder> reminders, AppSettings settings) {
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = DateTime.now();
      for (final r in reminders.where((r) => r.enabled)) {
        final occ = nextOccurrences(r, settings,
            from: now.subtract(const Duration(minutes: 1)), count: 1);
        if (occ.isEmpty) continue;
        final t = occ.first;
        // 命中当前这一分钟，且本次未触发过。
        final diff = now.difference(t).inSeconds;
        final key = '${r.id}_${t.millisecondsSinceEpoch}';
        if (diff >= 0 && diff < 60 && !_lastFiredForeground.containsKey(key)) {
          _lastFiredForeground[key] = now;
          _notifications.showNow(
            id: r.id.hashCode & 0x7fffffff,
            title: '${r.emoji} ${r.title}',
            body: _bodyFor(r),
            sound: r.soundEnabled,
          );
        }
      }
    });
  }

  String _bodyFor(Reminder r) {
    switch (r.title) {
      case '喝水':
        return '该喝水啦，给身体补充点水分 💧';
      case '起身走动':
        return '起来活动一下，伸展伸展身体吧';
      case '护眼远眺':
        return '让眼睛休息一下，远眺 20 秒';
      case '久坐提醒':
        return '已经坐了挺久了，站起来走两步';
      default:
        return '${r.title} 时间到啦';
    }
  }

  void dispose() {
    _ticker?.cancel();
  }
}
