import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../app/config/app_theme.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/photo_picker.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../models/rental_model.dart';
import '../providers/rental_provider.dart';

/// Opens the return checklist for [rental]. Resolves `true` when confirmed.
Future<bool?> showReturnConditionSheet(
  BuildContext context,
  RentalModel rental,
) {
  return showAppSheet<bool>(context, ReturnConditionSheet(rental: rental));
}

class ReturnConditionSheet extends StatefulWidget {
  const ReturnConditionSheet({super.key, required this.rental});

  final RentalModel rental;

  @override
  State<ReturnConditionSheet> createState() => _ReturnConditionSheetState();
}

class _ReturnConditionSheetState extends State<ReturnConditionSheet> {
  static const List<String> _checks = <String>[
    'Semua kelengkapan lengkap',
    'Tidak ada sobek, patah, atau rusak',
    'Sudah dibersihkan',
  ];

  final List<bool> _checked = <bool>[false, false, false];
  String? _photo;
  bool _saving = false;

  Future<void> _confirm() async {
    if (!_checked.every((bool v) => v) || _photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Centang semua kondisi dan unggah foto alat')),
      );
      return;
    }

    setState(() => _saving = true);
    await context.read<RentalProvider>().returnRental(
          widget.rental,
          conditionPhotoAfter: _photo!,
        );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final RentalModel rental = widget.rental;
    final RentalStatus status = DateHelpers.statusOf(
      storedStatus: rental.status,
      start: rental.startDate,
      end: rental.endDate,
    );
    final File? beforePhoto =
        FileStorageService.instance.fileIfExists(rental.conditionPhotoBefore);

    return SheetShell(
      title: rental.gearTitle,
      subtitle: 'Penyewa ${rental.renterName}, '
          '${DateHelpers.statusInfo(status).label.toLowerCase()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (beforePhoto != null) ...<Widget>[
            const Text(
              'Kondisi saat diambil',
              style: TextStyle(fontSize: 12, color: AppColors.mute),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                beforePhoto,
                height: 110,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'Cek kondisi alat',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.mute,
            ),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < _checks.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CheckRow(
                label: _checks[i],
                value: _checked[i],
                onChanged: (bool value) =>
                    setState(() => _checked[i] = value),
              ),
            ),
          const SizedBox(height: 8),
          PhotoPicker(
            path: _photo,
            emptyLabel: 'Unggah foto kondisi alat saat dikembalikan',
            changeLabel: 'Ganti foto kondisi alat',
            onChanged: (String value) => setState(() => _photo = value),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Konfirmasi pengembalian',
            isLoading: _saving,
            onPressed: _saving ? null : _confirm,
          ),
        ],
      ),
    );
  }
}
/// Inset checklist row with a neumorphic square checkbox.
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.neumorphShadow.withValues(alpha: 0.2),
              offset: const Offset(2, 2),
              blurRadius: 5,
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? AppColors.primaryTeal : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                boxShadow: value ? null : AppTheme.smallShadow,
              ),
              child: value
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

