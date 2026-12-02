import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/config/app_colors.dart';
import '../../../app/config/app_config.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/phone_helper.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_shell.dart';
import '../models/rental_model.dart';
import '../providers/rental_provider.dart';

/// Opens the simulated QRIS payment sheet. Resolves `true` once paid.
Future<bool?> showQrisPaymentModal(
  BuildContext context, {
  required RentalModel draft,
}) {
  return showAppSheet<bool>(context, QrisPaymentModal(draft: draft));
}

/// QRIS checkout: QR image, 10-minute countdown, confirm/cancel.
///
/// Payment is simulated — pressing "Konfirmasi" activates the order, writes it
/// to Hive, deducts stock and schedules the return reminder.
class QrisPaymentModal extends StatefulWidget {
  const QrisPaymentModal({super.key, required this.draft});

  final RentalModel draft;

  @override
  State<QrisPaymentModal> createState() => _QrisPaymentModalState();
}

class _QrisPaymentModalState extends State<QrisPaymentModal> {
  Timer? _timer;
  Duration _remaining = const Duration(minutes: AppConfig.paymentWindowMinutes);
  bool _expired = false;
  bool _paying = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _remaining = const Duration(minutes: AppConfig.paymentWindowMinutes);
    _expired = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remaining.inSeconds <= 1) {
          _remaining = Duration.zero;
          _expired = true;
          timer.cancel();
        } else {
          _remaining -= const Duration(seconds: 1);
        }
      });
    });
  }

  String get _countdownLabel {
    final int total = _remaining.inSeconds < 0 ? 0 : _remaining.inSeconds;
    final String minutes = (total ~/ 60).toString().padLeft(2, '0');
    final String seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get _payload =>
      '${AppConfig.qrisMerchantPayload}|${widget.draft.id}'
      '|${widget.draft.totalPrice.toStringAsFixed(0)}';

  Future<void> _confirm() async {
    if (_expired || _paying) return;

    setState(() => _paying = true);
    final String? error = await context.read<RentalProvider>().confirmPayment(
      widget.draft.id,
    );
    if (!mounted) return;
    setState(() => _paying = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    _timer?.cancel();
    Navigator.of(context).pop(true);
  }

  void _cancel() {
    context.read<RentalProvider>().discardDraft(widget.draft.id);
    _timer?.cancel();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final RentalModel order = widget.draft;

    return SheetShell(
      title: 'Pembayaran QRIS',
      subtitle: 'Simulasi — tidak ada uang yang benar-benar ditarik',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          InsetPanel(
            child: Column(
              children: <Widget>[
                _InfoRow(label: 'No. order', value: order.id),
                const SizedBox(height: 8),
                _InfoRow(
                  label: 'Penyewa',
                  value:
                      '${order.renterName} · '
                      '${PhoneHelper.toDisplay(order.renterPhone)}',
                ),
                const SizedBox(height: 8),
                _InfoRow(label: 'Barang', value: order.gearTitle),
                const SizedBox(height: 8),
                _InfoRow(label: 'Jumlah', value: '${order.quantity} unit'),
                const SizedBox(height: 8),
                _InfoRow(
                  label: 'Periode',
                  value:
                      '${DateHelpers.formatShortDate(order.startDate)} – '
                      '${DateHelpers.formatShortDate(order.endDate)} '
                      '(${order.durationDays} hari)',
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  label: 'Deposit',
                  value: CurrencyFormatter.formatRp(order.depositFee),
                ),
                if (order.discountAmount > 0) ...<Widget>[
                  const SizedBox(height: 8),
                  _InfoRow(
                    label: 'Diskon hemat 10%',
                    value:
                        '- ${CurrencyFormatter.formatRp(order.discountAmount)}',
                    valueColor: AppColors.tintTealText,
                  ),
                ],
                const SizedBox(height: 10),
                Container(height: 1, color: AppColors.line),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Text(
                      'Total tagihan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatRp(order.totalPrice),
                      style: const TextStyle(
                        fontSize: 18,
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
          Center(
            child: Column(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.neumorphShadow.withValues(alpha: 0.28),
                        offset: const Offset(3, 3),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: _payload,
                    version: QrVersions.auto,
                    size: 188,
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'QRIS · Outdoorly (simulasi)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mute,
                  ),
                ),
                const SizedBox(height: 6),
                _CountdownChip(
                  label: _expired ? 'Waktu habis' : 'Berlaku $_countdownLabel',
                  expired: _expired,
                ),
              ],
            ),
          ),
          if (_expired) ...<Widget>[
            const SizedBox(height: 14),
            const Text(
              'Batas waktu pembayaran tercapai. Buat QR baru untuk melanjutkan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.tintRedText),
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Buat QR baru',
              icon: Icons.refresh,
              onPressed: () => setState(_startCountdown),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Konfirmasi pembayaran',
            icon: Icons.verified_outlined,
            isLoading: _paying,
            disabled: _expired,
            onPressed: _expired ? null : _confirm,
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Batalkan pesanan',
            onPressed: _paying ? null : _cancel,
          ),
          const SizedBox(height: 8),
          const Text(
            'Menutup halaman ini membatalkan pesanan dan stok tidak berkurang.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.mute),
          ),
        ],
      ),
    );
  }
}

/// Label/value row inside the order summary panel.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.mute),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Amber countdown pill; turns red once the window is over.
class _CountdownChip extends StatelessWidget {
  const _CountdownChip({required this.label, required this.expired});

  final String label;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: expired ? AppColors.tintRed : AppColors.tintAmber,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            expired ? Icons.timer_off_outlined : Icons.timer_outlined,
            size: 14,
            color: expired ? AppColors.tintRedText : AppColors.tintAmberText,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: expired ? AppColors.tintRedText : AppColors.tintAmberText,
            ),
          ),
        ],
      ),
    );
  }
}
