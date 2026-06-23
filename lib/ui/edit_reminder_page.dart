import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reminder.dart';
import '../state/reminders_provider.dart';
import 'format_utils.dart';

const List<String> _emojiChoices = [
  '⏰', '💧', '🚶', '👀', '🪑', '💊', '🧘', '🍎',
  '📞', '📚', '🏃', '☕', '🌙', '🧴', '🦷', '✅',
];

const List<int> _colorChoices = [
  0xFF4F8CFF, 0xFF34C759, 0xFFFF9500, 0xFFAF52DE,
  0xFFFF375F, 0xFF5AC8FA, 0xFFFFCC00, 0xFF8E8E93,
];

const List<int> _intervalPresets = [15, 30, 45, 60, 90, 120, 180, 240];

class EditReminderPage extends ConsumerStatefulWidget {
  const EditReminderPage({
    super.key,
    required this.reminder,
    required this.isNew,
  });

  final Reminder reminder;
  final bool isNew;

  @override
  ConsumerState<EditReminderPage> createState() => _EditReminderPageState();
}

class _EditReminderPageState extends ConsumerState<EditReminderPage> {
  late Reminder _draft;
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _draft = widget.reminder.copyWith();
    _titleController = TextEditingController(text: _draft.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _update(Reminder Function() build) => setState(() => _draft = build());

  Future<void> _pickTime(int initialMinutes, ValueChanged<int> onPick) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: initialMinutes ~/ 60, minute: initialMinutes % 60),
    );
    if (picked != null) onPick(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(appStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? '新建提醒' : '编辑提醒'),
        actions: [
          if (!widget.isNew)
            IconButton(
              tooltip: '删除',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await notifier.deleteReminder(_draft.id);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: '名称',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => _draft.title = v,
          ),
          const SizedBox(height: 20),
          _label('图标'),
          _emojiPicker(),
          const SizedBox(height: 20),
          _label('颜色'),
          _colorPicker(),
          const SizedBox(height: 20),
          _label('提醒方式'),
          SegmentedButton<ReminderType>(
            segments: const [
              ButtonSegment(
                  value: ReminderType.interval,
                  label: Text('间隔重复'),
                  icon: Icon(Icons.repeat)),
              ButtonSegment(
                  value: ReminderType.fixedTimes,
                  label: Text('固定时间'),
                  icon: Icon(Icons.schedule)),
            ],
            selected: {_draft.type},
            onSelectionChanged: (s) =>
                _update(() => _draft.copyWith(type: s.first)),
          ),
          const SizedBox(height: 20),
          if (_draft.type == ReminderType.interval)
            ..._intervalSection()
          else
            ..._fixedTimesSection(),
          const SizedBox(height: 20),
          _label('生效星期'),
          _weekdayPicker(),
          const SizedBox(height: 20),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('提醒声音'),
            value: _draft.soundEnabled,
            onChanged: (v) =>
                _update(() => _draft.copyWith(soundEnabled: v)),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              _draft.title = _titleController.text.trim().isEmpty
                  ? '提醒'
                  : _titleController.text.trim();
              if (widget.isNew) {
                await notifier.addReminder(_draft);
              } else {
                await notifier.updateReminder(_draft);
              }
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  List<Widget> _intervalSection() {
    return [
      _label('提醒间隔'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _intervalPresets.map((m) {
          final selected = _draft.intervalMinutes == m;
          return ChoiceChip(
            label: Text(m < 60 ? '$m 分钟' : '${m ~/ 60} 小时'),
            selected: selected,
            onSelected: (_) =>
                _update(() => _draft.copyWith(intervalMinutes: m)),
          );
        }).toList(),
      ),
      const SizedBox(height: 20),
      _label('每天生效时段'),
      Row(
        children: [
          Expanded(
            child: _timeTile(
              '开始',
              _draft.activeStartMinutes,
              () => _pickTime(
                _draft.activeStartMinutes,
                (m) => _update(() => _draft.copyWith(activeStartMinutes: m)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _timeTile(
              '结束',
              _draft.activeEndMinutes,
              () => _pickTime(
                _draft.activeEndMinutes,
                (m) => _update(() => _draft.copyWith(activeEndMinutes: m)),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _fixedTimesSection() {
    final times = List<int>.from(_draft.fixedTimes)..sort();
    return [
      _label('提醒时间点'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ...times.map((t) => InputChip(
                label: Text(minutesToHHmm(t)),
                onDeleted: () => _update(() {
                  final list = List<int>.from(_draft.fixedTimes)..remove(t);
                  return _draft.copyWith(fixedTimes: list);
                }),
              )),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('添加'),
            onPressed: () => _pickTime(9 * 60, (m) {
              if (_draft.fixedTimes.contains(m)) return;
              _update(() {
                final list = List<int>.from(_draft.fixedTimes)..add(m);
                return _draft.copyWith(fixedTimes: list);
              });
            }),
          ),
        ],
      ),
    ];
  }

  Widget _timeTile(String label, int minutes, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(minutesToHHmm(minutes),
              style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }

  Widget _emojiPicker() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _emojiChoices.map((e) {
        final selected = _draft.emoji == e;
        return GestureDetector(
          onTap: () => _update(() => _draft.copyWith(emoji: e)),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary, width: 2)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(e, style: const TextStyle(fontSize: 20)),
          ),
        );
      }).toList(),
    );
  }

  Widget _colorPicker() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _colorChoices.map((c) {
        final selected = _draft.colorValue == c;
        return GestureDetector(
          onTap: () => _update(() => _draft.copyWith(colorValue: c)),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Color(c),
              shape: BoxShape.circle,
              border: selected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 3)
                  : null,
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _weekdayPicker() {
    return Wrap(
      spacing: 8,
      children: List.generate(7, (i) {
        final day = i + 1;
        final selected = _draft.activeDays.contains(day);
        return FilterChip(
          label: Text(kWeekdayLabels[i]),
          selected: selected,
          onSelected: (v) => _update(() {
            final days = Set<int>.from(_draft.activeDays);
            if (v) {
              days.add(day);
            } else if (days.length > 1) {
              days.remove(day);
            }
            return _draft.copyWith(activeDays: days);
          }),
        );
      }),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}
