import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/reminder_model.dart';
import '../providers/reminder_provider.dart';
import '../widgets/add_reminder_sheet.dart';

/// PENGINGAT — return reminders with ON/OFF switches.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final bool? saved = await showAddReminderSheet(context);
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengingat dijadwalkan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ReminderProvider reminders = context.watch<ReminderProvider>();
    final List<ReminderModel> list = reminders.reminders;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Pengingat kembali',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.ink,
                ),
              ),
            ),
            NeumorphicSmall(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              onTap: () => _add(context),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.add, size: 15, color: AppColors.primaryTeal),
                  SizedBox(width: 4),
                  Text(
                    'Tambah',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryTeal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          const NeumorphicCard(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              children: <Widget>[
                NeumorphicIconBadge(
                  icon: Icons.notifications_none_rounded,
                  size: 44,
                  iconSize: 22,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada pengingat. Setiap sewa baru otomatis membuat satu pengingat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.mute),
                ),
              ],
            ),
          )
        else
          NeumorphicCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < list.length; i++) ...<Widget>[
                  if (i > 0) Container(height: 1, color: AppColors.line),
                  _ReminderRow(
                    reminder: list[i],
                    onToggle: () => reminders.toggleActive(list[i]),
                    onDelete: () async {
                      await reminders.deleteReminder(list[i]);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Pengingat dihapus')),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Single reminder row: bell, title, due date, countdown, switch, delete.
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.reminder,
    required this.onToggle,
    required this.onDelete,
  });

  final ReminderModel reminder;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final CountdownColor tone = DateHelpers.countdownColor(reminder.dueDate);
    final Color countdownColor = DateHelpers.countdownTextColor(tone);

    return Opacity(
      opacity: reminder.isActive ? 1 : 0.5,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            const NeumorphicIconBadge(
              icon: Icons.notifications_none_rounded,
              size: 38,
              iconSize: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    reminder.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tenggat ${DateHelpers.formatShortDate(reminder.dueDate)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.mute,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateHelpers.countdownLabel(reminder.dueDate),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: countdownColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            NeuSwitch(value: reminder.isActive, onChanged: (_) => onToggle()),
            const SizedBox(width: 8),
            CircleIconButton(
              icon: Icons.delete_outline,
              size: 32,
              iconSize: 16,
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
