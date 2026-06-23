import 'package:flutter/material.dart';

/// 提醒类型：间隔型（每隔固定分钟）/ 定点型（每天固定时间点）。
enum ReminderType { interval, fixedTimes }

/// 一条提醒的完整配置。
///
/// 时间点统一用「距离 0 点的分钟数」存储（0-1439），方便 JSON 序列化与比较。
class Reminder {
  Reminder({
    required this.id,
    required this.title,
    this.emoji = '⏰',
    this.colorValue = 0xFF4F8CFF,
    this.type = ReminderType.interval,
    this.intervalMinutes = 45,
    List<int>? fixedTimes,
    Set<int>? activeDays,
    this.activeStartMinutes = 8 * 60,
    this.activeEndMinutes = 22 * 60,
    this.soundEnabled = true,
    this.enabled = true,
  })  : fixedTimes = fixedTimes ?? <int>[9 * 60, 15 * 60, 20 * 60],
        activeDays = activeDays ?? {1, 2, 3, 4, 5, 6, 7};

  final String id;
  String title;

  /// 列表里展示的 emoji 图标。
  String emoji;

  /// 主题色（ARGB int）。
  int colorValue;

  ReminderType type;

  /// 间隔型：每隔多少分钟提醒一次。
  int intervalMinutes;

  /// 定点型：每天的提醒时间点（距 0 点分钟数）。
  List<int> fixedTimes;

  /// 生效的星期几（1=周一 ... 7=周日）。
  Set<int> activeDays;

  /// 每天生效时段起点（距 0 点分钟数）。
  int activeStartMinutes;

  /// 每天生效时段终点（距 0 点分钟数）。
  int activeEndMinutes;

  bool soundEnabled;
  bool enabled;

  Color get color => Color(colorValue);

  TimeOfDay get activeStart =>
      TimeOfDay(hour: activeStartMinutes ~/ 60, minute: activeStartMinutes % 60);

  TimeOfDay get activeEnd =>
      TimeOfDay(hour: activeEndMinutes ~/ 60, minute: activeEndMinutes % 60);

  Reminder copyWith({
    String? title,
    String? emoji,
    int? colorValue,
    ReminderType? type,
    int? intervalMinutes,
    List<int>? fixedTimes,
    Set<int>? activeDays,
    int? activeStartMinutes,
    int? activeEndMinutes,
    bool? soundEnabled,
    bool? enabled,
  }) {
    return Reminder(
      id: id,
      title: title ?? this.title,
      emoji: emoji ?? this.emoji,
      colorValue: colorValue ?? this.colorValue,
      type: type ?? this.type,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      fixedTimes: fixedTimes ?? List<int>.from(this.fixedTimes),
      activeDays: activeDays ?? Set<int>.from(this.activeDays),
      activeStartMinutes: activeStartMinutes ?? this.activeStartMinutes,
      activeEndMinutes: activeEndMinutes ?? this.activeEndMinutes,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'colorValue': colorValue,
        'type': type.name,
        'intervalMinutes': intervalMinutes,
        'fixedTimes': fixedTimes,
        'activeDays': activeDays.toList()..sort(),
        'activeStartMinutes': activeStartMinutes,
        'activeEndMinutes': activeEndMinutes,
        'soundEnabled': soundEnabled,
        'enabled': enabled,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'] as String,
      title: json['title'] as String? ?? '提醒',
      emoji: json['emoji'] as String? ?? '⏰',
      colorValue: json['colorValue'] as int? ?? 0xFF4F8CFF,
      type: ReminderType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ReminderType.interval,
      ),
      intervalMinutes: json['intervalMinutes'] as int? ?? 45,
      fixedTimes:
          (json['fixedTimes'] as List?)?.map((e) => e as int).toList() ??
              <int>[9 * 60, 15 * 60, 20 * 60],
      activeDays:
          (json['activeDays'] as List?)?.map((e) => e as int).toSet() ??
              {1, 2, 3, 4, 5, 6, 7},
      activeStartMinutes: json['activeStartMinutes'] as int? ?? 8 * 60,
      activeEndMinutes: json['activeEndMinutes'] as int? ?? 22 * 60,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}
