import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notification_service.dart';
import '../state/reminders_provider.dart';
import 'format_utils.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  bool get _isApple =>
      !kIsWeb && (Platform.isIOS || Platform.isMacOS);

  bool get _isDesktop =>
      !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  Future<void> _pickTime(
    BuildContext context,
    int initialMinutes,
    ValueChanged<int> onPick,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          TimeOfDay(hour: initialMinutes ~/ 60, minute: initialMinutes % 60),
    );
    if (picked != null) onPick(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appStateProvider).settings;
    final notifier = ref.read(appStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('启用提醒'),
            subtitle: const Text('关闭后所有提醒暂停'),
            value: settings.globalEnabled,
            onChanged: (v) => notifier
                .updateSettings(settings.copyWith(globalEnabled: v)),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('勿扰时段'),
            subtitle: const Text('该时段内不发送提醒'),
            value: settings.dndEnabled,
            onChanged: (v) =>
                notifier.updateSettings(settings.copyWith(dndEnabled: v)),
          ),
          if (settings.dndEnabled) ...[
            ListTile(
              title: const Text('开始时间'),
              trailing: Text(minutesToHHmm(settings.dndStartMinutes)),
              onTap: () => _pickTime(
                context,
                settings.dndStartMinutes,
                (m) => notifier
                    .updateSettings(settings.copyWith(dndStartMinutes: m)),
              ),
            ),
            ListTile(
              title: const Text('结束时间'),
              trailing: Text(minutesToHHmm(settings.dndEndMinutes)),
              onTap: () => _pickTime(
                context,
                settings.dndEndMinutes,
                (m) => notifier
                    .updateSettings(settings.copyWith(dndEndMinutes: m)),
              ),
            ),
          ],
          const Divider(),
          if (_isDesktop) ...[
            SwitchListTile(
              title: const Text('关闭时隐藏到托盘'),
              subtitle: const Text('点击关闭按钮收起到托盘，提醒继续运行'),
              value: settings.closeToTray,
              onChanged: (v) =>
                  notifier.updateSettings(settings.copyWith(closeToTray: v)),
            ),
            SwitchListTile(
              title: const Text('开机自启动'),
              subtitle: const Text('系统启动时自动在后台运行'),
              value: settings.launchAtStartup,
              onChanged: (v) => notifier
                  .updateSettings(settings.copyWith(launchAtStartup: v)),
            ),
            const Divider(),
          ],
          if (_isApple)
            SwitchListTile(
              title: const Text('iCloud 同步'),
              subtitle: const Text('在 iPhone 与 Mac 间同步提醒'),
              value: settings.icloudSyncEnabled,
              onChanged: (v) => notifier
                  .updateSettings(settings.copyWith(icloudSyncEnabled: v)),
            ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('开启通知权限'),
            subtitle: const Text('若收不到提醒，点此重新授权'),
            onTap: () => NotificationService.instance.requestPermissions(),
          ),
          ListTile(
            leading: const Icon(Icons.send_outlined),
            title: const Text('发送测试通知'),
            onTap: () async {
              await NotificationService.instance.showNow(
                id: 999999,
                title: '测试通知',
                body: '如果你看到这条，说明通知工作正常 ✅',
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已发送测试通知')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
