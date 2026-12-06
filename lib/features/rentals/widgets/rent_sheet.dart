import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/config/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/phone_helper.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/neumorphic_card.dart';
import '../../../core/widgets/photo_picker.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../auth/presentation/screens/login_screen.dart';
import '../../gear_catalog/models/gear_model.dart';
import '../../gear_catalog/providers/gear_provider.dart';
import '../models/rental_model.dart';
import '../providers/rental_provider.dart';
import '../utils/pricing_engine.dart';
import 'qris_payment_modal.dart';

/// Opens the order form, then the simulated QRIS payment sheet.
/// Resolves `true` only when the payment was confirmed.
///
/// If an [AuthProvider] is present and the user is not signed in yet, prompts
/// them to sign in first before opening the order form.
Future<bool?> showRentSheet(BuildContext context, {String? gearId}) async {
  AuthProvider? auth;
  try {
    auth = context.read<AuthProvider>();
  } on ProviderNotFoundException {
    auth = null;
  }

  if (auth != null && !auth.isAuthenticated) {
    final bool? wantSignIn = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Masuk terlebih dahulu',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          content: const Text(
            'Masuk terlebih dahulu untuk melakukan aksi ini.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.mute,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.mute),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryTeal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Masuk'),
            ),
          ],
        );
      },
    );

    if (wantSignIn != true || !context.mounted) return false;
    auth.clearError();
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
    );
    if (!context.mounted || !auth.isAuthenticated) return false;
    if (auth.user?.isVendor ?? false) return false;
  }

  final bool? ready = await showAppSheet<bool>(
    context,
    RentSheet(preselectedGearId: gearId),
  );
  if (ready != true || !context.mounted) return false;

  final RentalProvider rentals = context.read<RentalProvider>();
  final RentalModel? draft = rentals.draft;
  if (draft == null) return false;

  final bool? paid = await showQrisPaymentModal(context, draft: draft);
  if (paid != true) {
    rentals.discardDraft(draft.id);
    return false;
  }
  return true;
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
  final TextEditingController _phone = TextEditingController();

  String? _gearId;
  DateTime? _start;
  DateTime? _end;
  String? _photo;
  bool _saving = false;

  /// Requested unit count. Clamped against `gear.stock` on every build so an
  /// out-of-band stock change can never leave the sheet in an invalid state.
  int _qty = 1;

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
    _phone.dispose();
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

  /// Builds the `pending_payment` order; the caller opens the QRIS modal.
  Future<void> _continue(GearModel gear, int quantity) async {
    if (!_formKey.currentState!.validate()) return;
    if (quantity < 1) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Jumlah unit minimal 1')));
      return;
    }
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi tanggal ambil dan kembali')),
      );
      return;
    }

    setState(() => _saving = true);
    final String? error = await context.read<RentalProvider>().createOrder(
      gear: gear,
      renterName: _name.text,
      renterPhone: _phone.text,
      startDate: _start!,
      endDate: _end!,
      quantity: quantity,
      conditionPhotoBefore: _photo,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final GearProvider catalog = context.watch<GearProvider>();
    final bool isLocked = widget.preselectedGearId != null;
    // Locked mode keeps the exact gear picked on the catalog card (even when it
    // just sold out), so the user never has to re-pick the item.
    final GearModel? gear = isLocked
        ? catalog.byId(widget.preselectedGearId!)
        : _gearFrom(catalog.availableGears);

    if (gear == null) {
      return SheetShell(
        title: 'Sewa alat',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: 8),
            Text(
              isLocked ? 'Alat yang dipilih sudah tidak ada di katalog.' : 'Belum ada alat yang tersedia. Tambah stok alat terlebih dahulu.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.mute),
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

    final bool available = gear.isAvailable && gear.stock > 0;
    final int maxQty = gear.stock;
    final int qty = maxQty < 1
        ? 0
        : (_qty < 1 ? 1 : (_qty > maxQty ? maxQty : _qty));

    final int days = _days;
    final RentalPricing pricing = PricingEngine.compute(
      pricePerDay: gear.pricePerDay,
      durationDays: days,
      depositFee: gear.depositFee,
      quantity: qty < 1 ? 1 : qty,
    );

    return SheetShell(
      title: 'Form order sewa',
      subtitle: 'Data penyewa untuk pembayaran QRIS',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (isLocked)
              _LockedGearField(gear: gear)
            else
              CustomDropdownField<String>(
                label: 'Alat',
                value: gear.id,
                items: catalog.availableGears
                    .map(
                      (GearModel g) => DropdownMenuItem<String>(
                        value: g.id,
                        child: Text(
                          '${g.name} (${CurrencyFormatter.formatRpPerDay(g.pricePerDay)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? value) => setState(() {
                  _gearId = value;
                  _qty = 1; // a different gear has a different stock ceiling
                }),
              ),
            const SizedBox(height: 14),
            _QuantityStepper(
              quantity: qty,
              maxStock: maxQty,
              onDecrement: qty <= 1
                  ? null
                  : () => setState(() => _qty = qty - 1),
              onIncrement: maxQty < 1
                  ? null
                  : () {
                      if (qty >= maxQty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Maksimal stok tercapai'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                        return;
                      }
                      setState(() => _qty = qty + 1);
                    },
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
            CustomTextField(
              label: 'Nomor WhatsApp',
              hint: '081234567890',
              controller: _phone,
              keyboardType: TextInputType.phone,
              validator: (String? v) => PhoneHelper.normalize(v ?? '') == null
                  ? 'Nomor WhatsApp tidak valid'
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
                        'Sewa ${CurrencyFormatter.formatRp(gear.pricePerDay)}'
                        ' x $qty unit x $days hari',
                    value: CurrencyFormatter.formatRp(pricing.subtotal),
                  ),
                  if (pricing.hasDiscount) ...<Widget>[
                    const SizedBox(height: 8),
                    _CalcRow(
                      label: 'Diskon hemat 10%',
                      value:
                          '- ${CurrencyFormatter.formatRp(pricing.discountAmount)}',
                      valueColor: AppColors.tintTealText,
                    ),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: _DiscountBadge(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _CalcRow(
                    label:
                        'Deposit '
                        '(${CurrencyFormatter.formatRp(gear.depositFee)}'
                        ' x $qty unit)',
                    value: CurrencyFormatter.formatRp(pricing.depositTotal),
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
                        CurrencyFormatter.formatRp(pricing.total),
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
              label: available
                  ? 'Lanjut ke pembayaran QRIS'
                  : 'Stok habis · coba alat lain',
              icon: available ? Icons.qr_code_2 : null,
              isLoading: _saving,
              onPressed: !available || qty < 1 || _saving
                  ? null
                  : () => _continue(gear, qty),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label/value pair inside the calculator panel.
class _CalcRow extends StatelessWidget {
  const _CalcRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
  });

  final String label;
  final String value;
  final Color valueColor;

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
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

/// Small "hemat 10%" pill shown when the bundle discount kicks in.
class _DiscountBadge extends StatelessWidget {
  const _DiscountBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.tintTeal,
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Text(
        'Hemat 10% — sewa ≥ 3 hari / 2 kategori',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.tintTealText,
        ),
      ),
    );
  }
}

/// `[-] n [+]` control for the number of units rented.
///
/// `−` is disabled at the minimum (1 unit) and `+` stays tappable when the
/// counter already reached [maxStock] so the sheet can explain *why* it did not
/// increment ("Maksimal stok tercapai").
class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.maxStock,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final int maxStock;
  final VoidCallback? onDecrement;

  /// `null` disables the button (gear sold out); reaching [maxStock] must still
  /// call it so the caller can surface the warning.
  final VoidCallback? onIncrement;

  bool get _atMax => maxStock < 1 || quantity >= maxStock;

  @override
  Widget build(BuildContext context) {
    final bool soldOut = maxStock < 1;

    return FieldShell(
      label: 'Jumlah unit',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Sisa stok: $maxStock unit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: soldOut ? AppColors.tintRedText : AppColors.mute,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Pilih berapa unit yang disewa',
                    style: TextStyle(fontSize: 10.5, color: AppColors.mute),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            CircleIconButton(
              key: const Key('rent-qty-minus'),
              icon: Icons.remove,
              size: 34,
              iconSize: 16,
              onPressed: onDecrement,
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 46,
              height: 34,
              child: NeumorphicInset(
                padding: EdgeInsets.zero,
                radius: 10,
                child: Center(
                  child: Text(
                    '$quantity',
                    key: const Key('rent-qty-value'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: soldOut
                          ? AppColors.tintRedText
                          : AppColors.tintTealText,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleIconButton(
              key: const Key('rent-qty-plus'),
              icon: Icons.add,
              size: 34,
              iconSize: 16,
              iconColor: _atMax ? AppColors.mute : AppColors.primaryTeal,
              onPressed: onIncrement,
            ),
          ],
        ),
      ),
    );
  }
}

/// Read-only replacement for the gear dropdown when the order was started from
/// a catalog card: the item is fixed, only renter data + timeline can change.
class _LockedGearField extends StatelessWidget {
  const _LockedGearField({required this.gear});

  final GearModel gear;

  @override
  Widget build(BuildContext context) {
    final bool available = gear.isAvailable && gear.stock > 0;

    return FieldShell(
      label: 'Alat',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const NeumorphicIconBadge(
              icon: Icons.backpack_outlined,
              size: 34,
              iconSize: 16,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    gear.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      StatusBadge(
                        label:
                            '${CurrencyFormatter.formatRp(gear.pricePerDay)}/hari',
                        bgColor: AppColors.tintTeal,
                        textColor: AppColors.tintTealText,
                      ),
                      StatusBadge(
                        label:
                            'Deposit '
                            '${CurrencyFormatter.formatRp(gear.depositFee)}',
                        bgColor: AppColors.tintGrey,
                        textColor: AppColors.mute,
                      ),
                      Text(
                        available ? 'Stok ${gear.stock}' : 'Stok habis',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: available
                              ? AppColors.mute
                              : AppColors.tintRedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.lock_outline, size: 16, color: AppColors.mute),
          ],
        ),
      ),
    );
  }
}
