/// Static app configuration: store contact + payment simulation constants.
///
/// Everything here is a placeholder for the demo build — replace the WhatsApp
/// number and the QRIS payload with the real merchant data before shipping.
class AppConfig {
  const AppConfig._();

  /// Display name of the signed-in user (demo build, no auth yet).
  static const String userName = 'Rama';

  /// Outdoorly admin WhatsApp number in international format, digits only.
  /// TODO: replace with the real store number before release.
  static const String adminWhatsAppNumber = '628123456789';

  /// How long the simulated QRIS payment window stays open.
  static const int paymentWindowMinutes = 10;

  /// Dummy EMVCo-style merchant payload rendered inside the QRIS QR image.
  /// This is *not* a registered QRIS merchant — payment is simulated.
  static const String qrisMerchantPayload =
      '00020101021126610014ID.CO.QRIS.WWW0118936000000000000000';
}
