import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/photo_picker.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../../gear_catalog/models/gear_model.dart';
import '../../gear_catalog/providers/gear_provider.dart';
import '../providers/rental_provider.dart';

/// Opens the "Sewa alat" sheet. Resolves `true` when a rental was saved.
Future<bool?> showRentSheet(BuildContext context, {String? gearId}) {
  return showAppSheet<bool>(context, RentSheet(preselectedGearId: gearId));
}

class RentSheet extends StatefulWidget {
  const RentSheet({super.key, this.preselectedGearId});

  final String? preselectedGearId;

  @override
  State<RentSheet> createState() => _RentSheetState();
}

class _RentSheetState extends State<RentSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();

  String? _gearId;
  DateTime? _start;
  DateTime? _end;
  String? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final DateTime today = DateTime.now();
    _start = DateTime(today.year, today.month, today.day);
    _end = _start!.add(const Duration(days: 1));
    _gearId = widget.preselectedGearId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  GearModel? _gearFrom(List<GearModel> gears) {
    if (gears.isEmpty) return null;
    for (final GearModel gear in gears) {
      if (gear.id == _gearId) return gear;
    }
    return gears.first;
  }

  int get _days {
    if (_start == null || _end == null) return 1;
    final int raw = _end!.difference(_start!).inDays;
    return raw < 1 ? 1 : raw;
  }

  Future<void> _save(GearModel gear) async {
    if (!_formKey.currentState!.validate()) return;
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi tanggal ambil dan kembali')),
      );
      return;
    }

    setState(() => _saving = true);
    final String? error = await context.read<RentalProvider>().addRental(
          gear: gear,
          renterName: _name.text,
          startDate: _start!,
          endDate: _end!,
          conditionPhotoBefore: _photo,
        );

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
    final List<GearModel> available =
        context.watch<GearProvider>().availableGears;
    final GearModel? gear = _gearFrom(available);

    if (gear == null) {
      return SheetShell(
        title: 'Sewa alat',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: 8),
            const Text(
              'Belum ada alat yang tersedia. Tambah stok alat terlebih dahulu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.mute),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Tutup',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    }

    final int days = _days;
    final double rent = gear.pricePerDay * days;
    final double total = rent + gear.depositFee;

    return SheetShell(
      title: 'Sewa alat',
      subtitle: 'Total = harga per hari x durasi + deposit',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CustomDropdownField<String>(
              label: 'Alat',
              value: gear.id,
              items: available
                  .map((GearModel g) => DropdownMenuItem<String>(
                        value: g.id,
                        child: Text(
                          '${g.name} (${CurrencyFormatter.formatRpPerDay(g.pricePerDay)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(growable: false),
              onChanged: (String? value) => setState(() => _gearId = value),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Nama penyewa',
              hint: 'Rama',
              controller: _name,
              textCapitalization: TextCapitalization.words,
              validator: (String? v) => (v == null || v.trim().isEmpty)
                  ? 'Nama penyewa wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: CustomDateField(
                    label: 'Tanggal ambil',
                    value: _start,
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    onDateSelected: (DateTime date) => setState(() {
                      _start = date;
                      if (_end != null && _end!.isBefore(date)) {
                        _end = date.add(const Duration(days: 1));
                      }
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomDateField(
                    label: 'Tanggal kembali',
                    value: _end,
                    firstDate: _start,
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    onDateSelected: (DateTime date) =>
                        setState(() => _end = date),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InsetPanel(
              child: Column(
                children: <Widget>[
                  _CalcRow(label: 'Durasi', value: '$days hari'),
                  const SizedBox(height: 8),
                  _CalcRow(
                    label:
                        'Sewa ${CurrencyFormatter.formatRp(gear.pricePerDay)} x $days hari',
                    value: CurrencyFormatter.formatRp(rent),
                  ),
                  const SizedBox(height: 8),
                  _CalcRow(
                    label: 'Deposit',
                    value: CurrencyFormatter.formatRp(gear.depositFee),
                  ),
                  const SizedBox(height: 10),
                  Container(height: 1, color: AppColors.line),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Text(
                        'Total bayar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatRp(total),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.tintTealText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PhotoPicker(
              path: _photo,
              emptyLabel: 'Foto kondisi alat sebelum disewa (opsional)',
              changeLabel: 'Ganti foto kondisi alat',
              onChanged: (String value) => setState(() => _photo = value),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Simpan sewa',
              isLoading: _saving,
              onPressed: _saving ? null : () => _save(gear),
            ),
          ],
        ),
      ),
    );
  }
}
/// Label/value pair inside the calculator panel.
class _CalcRow extends StatelessWidget {
  const _CalcRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.mute),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

