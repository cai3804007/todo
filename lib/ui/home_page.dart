import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/preset_reminders.dart';
import '../models/reminder.dart';
import '../state/reminders_provider.dart';
import 'edit_reminder_page.dart';
import 'format_utils.dart';
import 'settings_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    // 每分钟刷新一次「下次提醒」倒计时展示。
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final reminders = appState.reminders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('提醒助手'),
        actions: [
          IconButton(
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, notifier.newBlankReminder(),
            isNew: true),
        icon: const Icon(Icons.add),
        label: const Text('自定义'),
      ),
      body: !appState.loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                if (!appState.settings.globalEnabled) _pausedBanner(context),
                _PresetSection(
                  onPick: (preset) => notifier.addPreset(preset),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '我的提醒',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (reminders.isEmpty)
                  _emptyState(context)
                else
                  ...reminders.map(
                    (r) => _ReminderCard(
                      reminder: r,
                      nextFire: notifier.nextFireTime(r),
                      onToggle: (v) => notifier.toggleReminder(r.id, v),
                      onTap: () => _openEditor(context, r, isNew: false),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _pausedBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.pause_circle_outline),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '所有提醒已在设置中暂停',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Text('🌱', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            '还没有提醒\n从上面选一个，或点击右下角自定义',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).hintColor,
                ),
          ),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, Reminder reminder,
      {required bool isNew}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditReminderPage(reminder: reminder, isNew: isNew),
      ),
    );
  }
}

class _PresetSection extends StatelessWidget {
  const _PresetSection({required this.onPick});

  final void Function(PresetReminder) onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '快速添加',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: kPresetReminders.map((p) {
            return ActionChip(
              avatar: Text(p.emoji, style: const TextStyle(fontSize: 16)),
              label: Text(p.title),
              onPressed: () {
                onPick(p);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('已添加「${p.title}」，每 ${p.intervalMinutes} 分钟提醒'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.reminder,
    required this.nextFire,
    required this.onToggle,
    required this.onTap,
  });

  final Reminder reminder;
  final DateTime? nextFire;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = reminder.type == ReminderType.interval
        ? '每 ${reminder.intervalMinutes} 分钟 · ${formatActiveDays(reminder.activeDays)}'
        : '${reminder.fixedTimes.length} 个时间点 · ${formatActiveDays(reminder.activeDays)}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: reminder.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(reminder.emoji,
                    style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.notifications_active_outlined,
                            size: 14,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          reminder.enabled
                              ? formatNextFire(nextFire)
                              : '已关闭',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Switch(value: reminder.enabled, onChanged: onToggle),
            ],
          ),
        ),
      ),
    );
  }
}
