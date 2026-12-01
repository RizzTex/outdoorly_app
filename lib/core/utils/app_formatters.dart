import 'package:intl/intl.dart';

import 'date_helpers.dart';

/// Locale-aware date formatting backed by `intl`, with a pure-Dart fallback.
///
/// `intl`'s locale data must be initialised (`initializeDateFormatting`) before
/// `DateFormat` can be used. Unit tests (and any platform where that init
/// failed) transparently fall back to [DateHelpers.formatLongDate].
class AppFormatters {
  const AppFormatters._();

  static bool _localeReady = false;

  /// Called once from `main()` after `initializeDateFormatting('id_ID')`.
  static void markLocaleReady() => _localeReady = true;

  /// `1 Desember 2026`
  static String formatLongDate(DateTime date) {
    if (_localeReady) {
      try {
        return DateFormat('d MMMM yyyy', 'id_ID').format(date);
      } catch (_) {
        // Fall through to the dependency-free formatter.
      }
    }
    return DateHelpers.formatLongDate(date);
  }
}
