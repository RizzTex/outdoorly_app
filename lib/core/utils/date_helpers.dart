import 'package:flutter/material.dart';

import '../../app/config/app_colors.dart';

/// Color tone for countdown labels.
enum CountdownColor { teal, amber, red }

/// Rental status derived from dates + stored status.
enum RentalStatus { booked, active, dueToday, overdue, returned }

/// Display metadata for a [RentalStatus] badge.
class RentalStatusInfo {
  const RentalStatusInfo({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;
}

/// Date math + Indonesian date labels (ported from the blueprint's JS helpers).
///
/// Every comparison is *date-only* (time zeroed) so a rental due today never
/// flips to "overdue" because of the current hour.
class DateHelpers {
  const DateHelpers._();

  static const List<String> _monthsShort = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const List<String> _monthsLong = <String>[
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  static DateTime get today {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime toDateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String toIso(DateTime date) {
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Whole days from [from] to [to] (date-only).
  static int daysBetween(DateTime from, DateTime to) =>
      toDateOnly(to).difference(toDateOnly(from)).inDays;

  /// Days from today to [target]. Negative = target is in the past.
  static int daysLeft(DateTime target) => daysBetween(today, target);

  /// `H-3 pengembalian` · `Jatuh tempo hari ini` · `Terlambat 2 hari`
  static String countdownLabel(DateTime target) {
    final int d = daysLeft(target);
    if (d > 0) return 'H-$d pengembalian';
    if (d == 0) return 'Jatuh tempo hari ini';
    return 'Terlambat ${-d} hari';
  }

  /// Blueprint `cdc()` mapping: red when overdue, amber within 1 day.
  static CountdownColor countdownColor(DateTime target) {
    final int d = daysLeft(target);
    if (d < 0) return CountdownColor.red;
    if (d <= 1) return CountdownColor.amber;
    return CountdownColor.teal;
  }

  static Color countdownTextColor(CountdownColor tone) {
    return switch (tone) {
      CountdownColor.red => AppColors.tintRedText,
      CountdownColor.amber => AppColors.tintAmberText,
      CountdownColor.teal => AppColors.tintTealText,
    };
  }

  /// `30 Nov` with Indonesian month abbreviations.
  static String formatShortDate(DateTime date) =>
      '${date.day} ${_monthsShort[date.month - 1]}';

  /// `30 November 2026` — used by the WhatsApp message and the QR ticket.
  static String formatLongDate(DateTime date) =>
      '${date.day} ${_monthsLong[date.month - 1]} ${date.year}';

  /// Percentage (0–100) of the rental window already elapsed.
  static int rentalProgress(DateTime start, DateTime end) {
    final int total = daysBetween(start, end).clamp(1, 99999);
    final int elapsed = daysBetween(start, today).clamp(0, total);
    return ((elapsed / total) * 100).round();
  }

  /// Combines the stored status with date-derived state (blueprint `st()`).
  static RentalStatus statusOf({
    required String storedStatus,
    required DateTime start,
    required DateTime end,
  }) {
    if (storedStatus == 'returned') return RentalStatus.returned;
    final int toEnd = daysLeft(end);
    if (toEnd < 0) return RentalStatus.overdue;
    if (toEnd == 0) return RentalStatus.dueToday;
    if (daysLeft(start) > 0) return RentalStatus.booked;
    return RentalStatus.active;
  }

  static RentalStatusInfo statusInfo(RentalStatus status) {
    return switch (status) {
      RentalStatus.booked => const RentalStatusInfo(
          label: 'Dipesan',
          background: AppColors.tintTeal,
          foreground: AppColors.tintTealText,
        ),
      RentalStatus.active => const RentalStatusInfo(
          label: 'Disewa',
          background: AppColors.tintTeal,
          foreground: AppColors.tintTealText,
        ),
      RentalStatus.dueToday => const RentalStatusInfo(
          label: 'Siap dikembalikan',
          background: AppColors.tintAmber,
          foreground: AppColors.tintAmberText,
        ),
      RentalStatus.overdue => const RentalStatusInfo(
          label: 'Terlambat',
          background: AppColors.tintRed,
          foreground: AppColors.tintRedText,
        ),
      RentalStatus.returned => const RentalStatusInfo(
          label: 'Dikembalikan',
          background: AppColors.tintGrey,
          foreground: AppColors.mute,
        ),
    };
  }
}
