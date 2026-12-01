import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../providers/reminder_provider.dart';

/// Opens the "Pengingat kembali" sheet. Resolves `true` when scheduled.
Future<bool?> showAddReminderSheet(BuildContext context) {
  return showAppSheet<bool>(context, const AddReminderSheet());
}

class AddReminderSheet extends StatefulWidget {
  const AddReminderSheet({super.key});

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  DateTime? _date;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_date == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi judul dan tanggal kembali')),
      );
      return;
    }

    setState(() => _saving = true);
    final String? error = await context
        .read<ReminderProvider>()
        .addReminder(title: _title.text, dueDate: _date!);

    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SheetShell(
      title: 'Pengingat kembali',
      subtitle: 'Notifikasi dikirim pukul 08.00 waktu setempat',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CustomTextField(
              label: 'Judul',
              hint: 'Kembalikan tenda dan carrier',
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              validator: (String? v) => (v == null || v.trim().isEmpty)
                  ? 'Judul pengingat wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            CustomDateField(
              label: 'Tanggal kembali',
              value: _date,
              onDateSelected: (DateTime date) => setState(() => _date = date),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Jadwalkan pengingat',
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
