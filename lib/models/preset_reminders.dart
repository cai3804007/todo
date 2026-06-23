import 'package:uuid/uuid.dart';

import 'reminder.dart';

/// 一键添加的预设提醒模板。
class PresetReminder {
  const PresetReminder({
    required this.title,
    required this.emoji,
    required this.colorValue,
    required this.intervalMinutes,
  });

  final String title;
  final String emoji;
  final int colorValue;
  final int intervalMinutes;

  Reminder toReminder() => Reminder(
        id: const Uuid().v4(),
        title: title,
        emoji: emoji,
        colorValue: colorValue,
        type: ReminderType.interval,
        intervalMinutes: intervalMinutes,
      );
}

const List<PresetReminder> kPresetReminders = [
  PresetReminder(
    title: '喝水',
    emoji: '💧',
    colorValue: 0xFF4F8CFF,
    intervalMinutes: 45,
  ),
  PresetReminder(
    title: '起身走动',
    emoji: '🚶',
    colorValue: 0xFF34C759,
    intervalMinutes: 60,
  ),
  PresetReminder(
    title: '护眼远眺',
    emoji: '👀',
    colorValue: 0xFFFF9500,
    intervalMinutes: 30,
  ),
  PresetReminder(
    title: '久坐提醒',
    emoji: '🪑',
    colorValue: 0xFFAF52DE,
    intervalMinutes: 90,
  ),
  PresetReminder(
    title: '按时吃药',
    emoji: '💊',
    colorValue: 0xFFFF375F,
    intervalMinutes: 240,
  ),
  PresetReminder(
    title: '深呼吸放松',
    emoji: '🧘',
    colorValue: 0xFF5AC8FA,
    intervalMinutes: 120,
  ),
];
