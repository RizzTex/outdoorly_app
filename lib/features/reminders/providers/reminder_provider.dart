import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../../../core/services/notification_service.dart';
import '../models/reminder_model.dart';

/// Return reminders + their local notification scheduling.
class ReminderProvider extends ChangeNotifier {
  ReminderProvider({Box<ReminderModel>? hiveBox}) : _box = hiveBox {
    _load();
  }

  final Box<ReminderModel>? _box;
  final List<ReminderModel> _reminders = <ReminderModel>[];

  /// Sorted by nearest due date (blueprint `sortedReminders`).
  List<ReminderModel> get reminders {
    final List<ReminderModel> copy = List<ReminderModel>.from(_reminders)
      ..sort((ReminderModel a, ReminderModel b) => a.dueDate.compareTo(b.dueDate));
    return List<ReminderModel>.unmodifiable(copy);
  }

  int get activeCount =>
      _reminders.where((ReminderModel r) => r.isActive).length;

  bool get isEmpty => _reminders.isEmpty;

  void _load() {
    try {
      final Box<ReminderModel>? box = _box;
      if (box != null) {
        _reminders
          ..clear()
          ..addAll(box.values);
      }
      if (_reminders.isEmpty) {
        _reminders.addAll(_seedReminders());
      }
    } catch (e) {
      debugPrint('ReminderProvider load failed: $e');
      if (_reminders.isEmpty) {
        _reminders.addAll(_seedReminders());
      }
    }
  }

  /// Blueprint fallback when Hive is unavailable.
  List<ReminderModel> _seedReminders() {
    final DateTime today = DateTime.now();
    final DateTime tomorrow = today.add(const Duration(days: 1));
    return <ReminderModel>[
      ReminderModel(
        id: 201,
        title: 'Kembalikan Tenda Dome (Sewa #101)',
        dueDate: DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
      ),
      ReminderModel(
        id: 202,
        title: 'Kembalikan Carrier 60L (Sewa #102)',
        dueDate: DateTime(today.year, today.month, today.day),
      ),
    ];
  }

  /// Adds a reminder and schedules its local notification.
  /// Returns `null` on success, or a validation message.
  Future<String?> addReminder({
    required String title,
    required DateTime dueDate,
    String repeatType = 'none',
    bool schedule = true,
  }) async {
    if (title.trim().isEmpty) return 'Judul pengingat wajib diisi';

    final ReminderModel reminder = ReminderModel(
      id: _nextId(),
      title: title.trim(),
      dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
      repeatType: repeatType,
      isActive: true,
    );

    _reminders.add(reminder);
    await _persist(reminder);

    if (schedule) {
      await NotificationService.instance.scheduleReminder(
        id: reminder.id,
        title: reminder.title,
        dueDate: reminder.dueDate,
      );
    }

    notifyListeners();
    return null;
  }

  /// Toggles ON/OFF — also schedules or cancels the OS notification.
  Future<void> toggleActive(ReminderModel reminder) async {
    final int index = _indexOf(reminder.id);
    if (index == -1) return;

    final ReminderModel updated =
        _reminders[index].copyWith(isActive: !_reminders[index].isActive);
    _reminders[index] = updated;
    await _persist(updated);

    if (updated.isActive) {
      await NotificationService.instance.scheduleReminder(
        id: updated.id,
        title: updated.title,
        dueDate: updated.dueDate,
      );
    } else {
      await NotificationService.instance.cancelReminder(updated.id);
    }

    notifyListeners();
  }

  Future<void> deleteReminder(ReminderModel reminder) async {
    _reminders.removeWhere((ReminderModel r) => r.id == reminder.id);
    try {
      await _box?.delete(reminder.id);
    } catch (e) {
      debugPrint('ReminderProvider.deleteReminder persist failed: $e');
    }
    await NotificationService.instance.cancelReminder(reminder.id);
    notifyListeners();
  }

  /// Called by [RentalProvider] when a new rental is saved.
  Future<void> addReminderForRental({
    required String rentalId,
    required String gearTitle,
    required DateTime dueDate,
  }) async {
    await addReminder(
      title: 'Kembalikan $gearTitle (Sewa #${referenceOf(rentalId)})',
      dueDate: dueDate,
    );
  }

  /// Called by [RentalProvider] when a rental is returned.
  Future<void> deactivateForRental(String rentalId) async {
    final String suffix = referenceOf(rentalId);
    final List<ReminderModel> matches = _reminders
        .where((ReminderModel r) => r.title.contains('#$suffix'))
        .toList(growable: false);

    for (final ReminderModel reminder in matches) {
      final int index = _indexOf(reminder.id);
      if (index == -1) continue;
      final ReminderModel updated = _reminders[index].copyWith(isActive: false);
      _reminders[index] = updated;
      await _persist(updated);
      await NotificationService.instance.cancelReminder(updated.id);
    }

    if (matches.isNotEmpty) notifyListeners();
  }
  /// Reminder titles reference either a legacy `rent_101` id (short suffix
  /// `101`) or a QRIS order id (`OUT-…`, used verbatim).
  static String referenceOf(String rentalId) =>
      rentalId.startsWith('rent_')
          ? rentalId.replaceFirst('rent_', '')
          : rentalId;

  int _nextId() {
    // Android notification ids are 32-bit ints, so clamp the epoch millis.
    final int raw = DateTime.now().millisecondsSinceEpoch;
    return raw % 2147483647;
  }

  int _indexOf(int id) =>
      _reminders.indexWhere((ReminderModel r) => r.id == id);

  Future<void> _persist(ReminderModel reminder) async {
    try {
      await _box?.put(reminder.id, reminder);
    } catch (e) {
      debugPrint('ReminderProvider persist failed: $e');
    }
  }
}
