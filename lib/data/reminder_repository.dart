import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/app_settings.dart';
import '../models/reminder.dart';
import 'sync_service.dart';

/// 本地持久化：把提醒与设置以 JSON 存到 App 文档目录。
///
/// 通过 [SyncService] 预留 iCloud 等云同步接口，默认不开启时为纯本地。
class ReminderRepository {
  ReminderRepository({SyncService? syncService})
      : _syncService = syncService ?? NoopSyncService();

  final SyncService _syncService;

  static const _fileName = 'remind_me_data.json';
  File? _file;

  Future<File> _dataFile() async {
    if (_file != null) return _file!;
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/$_fileName');
    return _file!;
  }

  /// 读取全部数据；本地不存在时尝试从云端拉取。
  Future<({List<Reminder> reminders, AppSettings settings})> load() async {
    final file = await _dataFile();

    if (!await file.exists()) {
      final remote = await _syncService.pull();
      if (remote != null) {
        await file.writeAsString(remote);
      }
    }

    if (!await file.exists()) {
      return (reminders: <Reminder>[], settings: AppSettings());
    }

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return (reminders: <Reminder>[], settings: AppSettings());
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final reminders = (map['reminders'] as List? ?? [])
          .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
          .toList();
      final settings = map['settings'] == null
          ? AppSettings()
          : AppSettings.fromJson(map['settings'] as Map<String, dynamic>);
      return (reminders: reminders, settings: settings);
    } catch (_) {
      return (reminders: <Reminder>[], settings: AppSettings());
    }
  }

  /// 写入全部数据，并按需推送到云端。
  Future<void> save(List<Reminder> reminders, AppSettings settings) async {
    final file = await _dataFile();
    final payload = jsonEncode({
      'version': 1,
      'reminders': reminders.map((e) => e.toJson()).toList(),
      'settings': settings.toJson(),
    });
    await file.writeAsString(payload);

    if (settings.icloudSyncEnabled) {
      await _syncService.push(payload);
    }
  }
}
