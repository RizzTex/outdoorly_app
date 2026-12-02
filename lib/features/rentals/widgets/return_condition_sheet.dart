import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../app/config/app_theme.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../../gear_catalog/models/gear_model.dart';
import '../../gear_catalog/providers/gear_provider.dart';
import '../models/rental_model.dart';
import '../providers/rental_provider.dart';
import '../utils/late_fee_calculator.dart';

/// Opens the return checklist for [rental].
/// Resolves the settled [LateFeeResult] when the return is confirmed.
///
/// [byVendor] switches the copy to the vendor hand-over inspection
/// ("Terima & Periksa Alat"); the checklist, photo proof, late-fee settlement
/// and stock restore are identical for both roles.
Future<LateFeeResult?> showReturnConditionSheet(
  BuildContext context,
  RentalModel rental, {
  bool byVendor = false,
}) {
  return showAppSheet<LateFeeResult>(
    context,
    ReturnConditionSheet(rental: rental, byVendor: byVendor),
  );
}

class ReturnConditionSheet extends StatefulWidget {
  const ReturnConditionSheet({
    super.key,
    required this.rental,
    this.byVendor = false,
  });

  final RentalModel rental;
  final bool byVendor;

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

  /// Fallback price when an old record has no `pricePerDay` stored.
  double get _pricePerDay {
    final RentalModel rental = widget.rental;
    if (rental.pricePerDay > 0) return rental.pricePerDay;
    final GearProvider gears = context.read<GearProvider>();
    final GearModel? gear = gears.byId(rental.gearId) ??
        gears.byTitle(rental.gearTitle);
    return gear?.pricePerDay ?? 0;
  }

  Future<void> _pick(ImageSource source) async {
    final String? saved =
        await FileStorageService.instance.pickAndSaveImage(source: source);
    if (saved != null && mounted) setState(() => _photo = saved);
  }

  Future<void> _confirm() async {
    if (!_checked.every((bool v) => v) || _photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Centang semua kondisi dan unggah foto alat')),
      );
      return;
    }

    setState(() => _saving = true);
    final LateFeeResult? fee = await context.read<RentalProvider>().returnRental(
          widget.rental,
          conditionPhotoAfter: _photo!,
        );

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop(fee);
  }

  @override
  Widget build(BuildContext context) {
    final RentalModel rental = widget.rental;
    final RentalStatus status = DateHelpers.statusOf(
      storedStatus: rental.status,
      start: rental.startDate,
      end: rental.endDate,
    );
    final File? beforePhoto = FileStorageService.instance
        .fileIfExists(rental.conditionPhotoBefore);
    final File? afterPhoto =
        FileStorageService.instance.fileIfExists(_photo);
    final LateFeeResult fee = LateFeeCalculator.compute(
      endDate: rental.endDate,
      pricePerDay: _pricePerDay,
      depositFee: rental.depositFee,
    );

    return SheetShell(
      title: widget.byVendor ? 'Terima & Periksa Alat' : rental.gearTitle,
      subtitle: widget.byVendor
          ? 'Inspeksi pengembalian · penyewa ${rental.renterName}'
          : 'Penyewa ${rental.renterName} · '
              '${DateHelpers.statusInfo(status).label.toLowerCase()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (widget.byVendor) ...<Widget>[
            Text(
              'Periksa kelengkapan dan kondisi fisik ${rental.gearTitle} '
              'sebelum diterima. Denda keterlambatan otomatis dipotong '
              'dari deposit.',
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: AppColors.mute,
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _PhotoBox(
                  label: 'Kondisi saat diambil',
                  file: beforePhoto,
                  emptyLabel: 'Belum ada foto',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PhotoBox(
                  label: 'Kondisi saat kembali',
                  file: afterPhoto,
                  emptyLabel: 'Ambil foto',
                  onTap: () => _pick(ImageSource.camera),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: () => _pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: const Text(
                'Pilih dari galeri',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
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
          _LateFeePanel(fee: fee, pricePerDay: _pricePerDay),
          const SizedBox(height: 18),
          PrimaryButton(
            label: widget.byVendor
                ? 'Terima alat & selesaikan'
                : 'Konfirmasi pengembalian',
            isLoading: _saving,
            onPressed: _saving ? null : _confirm,
          ),
        ],
      ),
    );
  }

}

/// Square photo frame with a caption; tapping it opens the picker.
class _PhotoBox extends StatelessWidget {
  const _PhotoBox({
    required this.label,
    required this.file,
    required this.emptyLabel,
    this.onTap,
  });

  final String label;
  final File? file;
  final String emptyLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.mute),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 108,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.neumorphShadow.withValues(alpha: 0.22),
                  offset: const Offset(2, 2),
                  blurRadius: 5,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: file != null
                ? Image.file(file!, fit: BoxFit.cover)
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.photo_camera_outlined,
                          size: 20,
                          color: AppColors.mute,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          emptyLabel,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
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

/// Deposit / late-fee settlement preview shown before confirming the return.
class _LateFeePanel extends StatelessWidget {
  const _LateFeePanel({required this.fee, required this.pricePerDay});

  final LateFeeResult fee;
  final double pricePerDay;

  @override
  Widget build(BuildContext context) {
    final Color tone =
        fee.isLate ? AppColors.tintAmberText : AppColors.tintTealText;

    return InsetPanel(
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                fee.isLate
                    ? Icons.warning_amber_rounded
                    : Icons.shield_outlined,
                size: 15,
                color: tone,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  fee.isLate
                      ? 'Terlambat ${fee.overdueDays} hari'
                      : 'Dikembalikan tepat waktu',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _MoneyRow(
            label: 'Deposit ditahan',
            value: CurrencyFormatter.formatRp(fee.depositFee),
          ),
          const SizedBox(height: 8),
          _MoneyRow(
            label: fee.isLate
                ? 'Denda ${fee.overdueDays} hari × '
                    '${CurrencyFormatter.formatRp(pricePerDay)}'
                : 'Denda keterlambatan',
            value: fee.isLate
                ? '- ${CurrencyFormatter.formatRp(fee.lateFee)}'
                : CurrencyFormatter.formatRp(0),
            valueColor: fee.isLate ? AppColors.tintRedText : AppColors.ink,
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: AppColors.line),
          const SizedBox(height: 10),
          _MoneyRow(
            label: 'Deposit dikembalikan',
            value: CurrencyFormatter.formatRp(fee.depositRefund),
            valueColor: AppColors.tintTealText,
            bold: true,
          ),
          if (fee.exceedsDeposit) ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              'Denda melebihi deposit — sisa denda ditagih terpisah.',
              style: TextStyle(fontSize: 10.5, color: AppColors.tintRedText),
            ),
          ],
        ],
      ),
    );
  }
}

/// Label/value money row inside the settlement panel.
class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: bold ? AppColors.ink : AppColors.mute,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
