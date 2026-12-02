import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/photo_picker.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../models/gear_model.dart';
import '../providers/gear_provider.dart';

/// Opens the "Tambah stok alat" sheet.
///
/// Pass [gearToEdit] to open the pre-filled vendor edit form
/// ("Edit Alat Katalog") instead. Resolves `true` when the gear was saved.
Future<bool?> showAddGearSheet(
  BuildContext context, {
  GearModel? gearToEdit,
}) {
  return showAppSheet<bool>(context, AddGearSheet(gearToEdit: gearToEdit));
}

class AddGearSheet extends StatefulWidget {
  const AddGearSheet({super.key, this.gearToEdit});

  /// When set, the sheet updates this gear instead of creating a new one.
  final GearModel? gearToEdit;

  @override
  State<AddGearSheet> createState() => _AddGearSheetState();
}

class _AddGearSheetState extends State<AddGearSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _deposit = TextEditingController();
  final TextEditingController _stock = TextEditingController(text: '1');

  String _category = 'Tenda';
  bool _available = true;
  String? _imagePath;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _deposit.dispose();
    _stock.dispose();
    super.dispose();
  }

  /// `true` when the form edits an existing gear instead of creating one.
  bool get _isEdit => widget.gearToEdit != null;

  @override
  void initState() {
    super.initState();
    final GearModel? gear = widget.gearToEdit;
    if (gear == null) return;

    _name.text = gear.name;
    _price.text = _formatNumber(gear.pricePerDay);
    _deposit.text = _formatNumber(gear.depositFee);
    _stock.text = '${gear.stock}';
    _category = GearModel.categories.contains(gear.category)
        ? gear.category
        : GearModel.categories.first;
    _available = gear.isAvailable;
    _imagePath = gear.imagePath;
  }

  /// `35000.0` → `35000` so the pre-filled inputs stay clean.
  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  String? _numberValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    final double? parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Angka tidak valid';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final GearProvider gears = context.read<GearProvider>();
    final GearModel? editing = widget.gearToEdit;
    final double pricePerDay = double.tryParse(_price.text.trim()) ?? 0;
    final double depositFee = double.tryParse(_deposit.text.trim()) ?? 0;
    final int stock = int.tryParse(_stock.text.trim()) ?? 1;

    final String? error = editing == null
        ? await gears.addGear(
            name: _name.text,
            category: _category,
            pricePerDay: pricePerDay,
            depositFee: depositFee,
            stock: stock,
            isAvailable: _available,
            imagePath: _imagePath,
          )
        : await gears.updateGear(
            editing.copyWith(
              name: _name.text,
              category: _category,
              pricePerDay: pricePerDay,
              depositFee: depositFee,
              stock: stock,
              isAvailable: _available,
              imagePath: _imagePath,
            ),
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
    return SheetShell(
      title: _isEdit ? 'Edit Alat Katalog' : 'Tambah stok alat',
      subtitle: _isEdit
          ? 'Perbarui nama, kategori, harga, deposit, atau stok alat'
          : 'Data alat langsung tersedia di katalog',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CustomTextField(
              label: 'Nama alat',
              hint: 'Tenda Dome Kapasitas 4 Orang',
              controller: _name,
              textCapitalization: TextCapitalization.words,
              validator: (String? v) => (v == null || v.trim().isEmpty)
                  ? 'Nama alat wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            CustomDropdownField<String>(
              label: 'Kategori',
              value: _category,
              items: GearModel.categories
                  .map((String c) => DropdownMenuItem<String>(
                        value: c,
                        child: Text(c),
                      ))
                  .toList(growable: false),
              onChanged: (String? value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: CustomTextField(
                    label: 'Harga per hari (Rp)',
                    hint: '35000',
                    controller: _price,
                    keyboardType: TextInputType.number,
                    validator: _numberValidator,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomTextField(
                    label: 'Deposit (Rp)',
                    hint: '50000',
                    controller: _deposit,
                    keyboardType: TextInputType.number,
                    validator: _numberValidator,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: CustomTextField(
                    label: 'Stok',
                    hint: '1',
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    validator: (String? v) {
                      final int? parsed = int.tryParse(v?.trim() ?? '');
                      if (parsed == null) return 'Wajib diisi';
                      if (parsed < (_isEdit ? 0 : 1)) {
                        return _isEdit
                            ? 'Stok tidak boleh negatif'
                            : 'Stok min. 1';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InsetPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'Tersedia',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        NeuSwitch(
                          value: _available,
                          onChanged: (bool value) =>
                              setState(() => _available = value),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PhotoPicker(
              path: _imagePath,
              emptyLabel: 'Ketuk untuk memilih foto alat',
              changeLabel: 'Ganti foto alat',
              onChanged: (String value) => setState(() => _imagePath = value),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: _isEdit ? 'Simpan Perubahan' : 'Simpan alat',
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
