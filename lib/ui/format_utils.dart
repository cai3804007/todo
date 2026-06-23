/// 把「距 0 点分钟数」格式化为 HH:mm。
String minutesToHHmm(int minutes) {
  final h = (minutes ~/ 60).toString().padLeft(2, '0');
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// 把下一次触发时间格式化为友好文案。
String formatNextFire(DateTime? time) {
  if (time == null) return '已暂停';
  final now = DateTime.now();
  final diff = time.difference(now);

  if (diff.inMinutes < 1) return '马上提醒';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟后';

  final sameDay =
      time.year == now.year && time.month == now.month && time.day == now.day;
  final hhmm =
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  if (sameDay) return '今天 $hhmm';

  final tomorrow = now.add(const Duration(days: 1));
  final isTomorrow = time.year == tomorrow.year &&
      time.month == tomorrow.month &&
      time.day == tomorrow.day;
  if (isTomorrow) return '明天 $hhmm';

  return '${time.month}月${time.day}日 $hhmm';
}

const List<String> kWeekdayLabels = ['一', '二', '三', '四', '五', '六', '日'];

String formatActiveDays(Set<int> days) {
  if (days.length == 7) return '每天';
  if (days.length == 5 &&
      days.containsAll({1, 2, 3, 4, 5}) &&
      !days.contains(6) &&
      !days.contains(7)) {
    return '工作日';
  }
  if (days.length == 2 && days.containsAll({6, 7})) return '周末';
  final sorted = days.toList()..sort();
  return sorted.map((d) => '周${kWeekdayLabels[d - 1]}').join(' ');
}
