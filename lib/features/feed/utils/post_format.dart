import 'package:intl/intl.dart';

class PostFormat {
  static String count(int count) {
    if (count < 1000) return count.toString();
    return NumberFormat.compact().format(count);
  }

  static String duration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
