import 'dart:math';

class U {
  static String two(int v) => v < 10 ? '0$v' : '$v';

  /// 1234 → 20:34
  static String duration(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    return '${two(s ~/ 60)}:${two(s % 60)}';
  }

  /// 1320 → 22 分钟
  static String minutesLabel(int seconds) {
    final m = (seconds / 60).round();
    return '$m 分钟';
  }

  static String dateKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

  static String todayKey() => dateKey(DateTime.now());

  static String dateLabel(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return dateKey(d);
  }

  static String dateTimeLabel(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.year}.${two(d.month)}.${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  static int daysBetween(String from, String to) {
    try {
      final a = DateTime.parse(from);
      final b = DateTime.parse(to);
      return DateTime(b.year, b.month, b.day).difference(DateTime(a.year, a.month, a.day)).inDays;
    } catch (_) {
      return 0;
    }
  }

  static int daysUntil(int? ms) {
    if (ms == null) return 0;
    final now = DateTime.now();
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  static String weekday(DateTime d) => const ['一', '二', '三', '四', '五', '六', '日'][d.weekday - 1];

  static List<T> shuffled<T>(List<T> input, {int? seed}) {
    final list = List<T>.from(input);
    list.shuffle(seed == null ? Random() : Random(seed));
    return list;
  }

  /// 全角转半角
  static String _halfWidth(String s) {
    final buf = StringBuffer();
    for (final rune in s.runes) {
      if (rune == 0x3000) {
        buf.write(' ');
      } else if (rune >= 0xFF01 && rune <= 0xFF5E) {
        buf.writeCharCode(rune - 0xFEE0);
      } else {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString();
  }

  static const _puncts = '，。、；：！？,.!?;:\'"“”‘’()（）【】[]{}<>《》 \t\r\n·—-_/\\|';

  static String normalizeFill(String input) {
    var s = _halfWidth(input).toLowerCase().trim();
    for (final p in _puncts.split('')) {
      s = s.replaceAll(p, '');
    }
    return s;
  }

  static const _cnDigits = {
    '零': 0, '〇': 0, '一': 1, '二': 2, '两': 2, '三': 3, '四': 4,
    '五': 5, '六': 6, '七': 7, '八': 8, '九': 9,
  };
  static const _cnUnits = {'十': 10, '百': 100, '千': 1000, '万': 10000};

  /// 纯中文数字转阿拉伯数字，无法解析返回 null
  static int? chineseNumber(String input) {
    final s = normalizeFill(input);
    if (s.isEmpty) return null;
    if (RegExp(r'^\d+$').hasMatch(s)) return int.tryParse(s);
    var total = 0;
    var section = 0;
    var number = 0;
    var lastUnit = 1;
    for (final ch in s.split('')) {
      if (_cnDigits.containsKey(ch)) {
        number = _cnDigits[ch]!;
      } else if (_cnUnits.containsKey(ch)) {
        final unit = _cnUnits[ch]!;
        if (unit == 10000) {
          section = (section + (number == 0 ? 1 : number) * lastUnit) * unit;
          total += section;
          section = 0;
        } else {
          if (number == 0) number = 1;
          section += number * unit;
        }
        number = 0;
        lastUnit = unit;
      } else {
        return null;
      }
    }
    return total + section + number;
  }

  static bool fillMatches(String input, List<String> accept) {
    final n = normalizeFill(input);
    if (n.isEmpty) return false;
    for (final a in accept) {
      if (normalizeFill(a) == n) return true;
    }
    final nv = chineseNumber(n);
    if (nv != null) {
      for (final a in accept) {
        final av = chineseNumber(a);
        if (av != null && av == nv) return true;
      }
    }
    return false;
  }

  static String percent(int a, int b) => b <= 0 ? '0%' : '${(a * 100 / b).round()}%';

  static String trimNum(double v, [int digits = 1]) {
    final s = v.toStringAsFixed(digits);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}
