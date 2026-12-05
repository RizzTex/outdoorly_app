import 'package:firebase_auth/firebase_auth.dart';

/// Domain-level authentication error with localized Indonesian messaging.
class AuthFailure implements Exception {
  const AuthFailure({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  /// Maps a [FirebaseAuthException] to an Indonesian [AuthFailure].
  factory AuthFailure.fromFirebaseAuthException(FirebaseAuthException e) {
    return AuthFailure(
      code: e.code,
      message: mapFirebaseAuthCode(e.code, detail: e.message),
    );
  }

  /// Translates Firebase Auth error codes into user-friendly Indonesian text.
  static String mapFirebaseAuthCode(String code, {String? detail}) {
    switch (code) {
      case 'email-already-in-use':
        return 'Email sudah dipakai oleh akun lain.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'user-not-found':
        return 'Akun dengan email tersebut tidak ditemukan.';
      case 'wrong-password':
        return 'Password yang Anda masukkan salah.';
      case 'invalid-credential':
        return 'Email atau password yang Anda masukkan salah.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan. Hubungi dukungan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Jaringan bermasalah. Periksa koneksi internet Anda.';
      case 'operation-not-allowed':
        return 'Metode login email/password belum diaktifkan di Firebase Console.';
      case 'channel-error':
        return 'Harap isi semua kolom yang diperlukan.';
      case 'requires-recent-login':
        return 'Sesi berakhir. Silakan login ulang untuk melanjutkan.';
      case 'user-mismatch':
        return 'Kredensial tidak cocok dengan akun yang sedang aktif.';
      case 'expired-action-code':
        return 'Tautan verifikasi atau reset sudah kedaluwarsa.';
      case 'invalid-action-code':
        return 'Tautan verifikasi atau reset tidak valid.';
      default:
        final String upperDetail = (detail ?? '').toUpperCase();
        if (upperDetail.contains('CONFIGURATION_NOT_FOUND')) {
          return 'Firebase Authentication belum diaktifkan di Firebase Console '
              '(CONFIGURATION_NOT_FOUND). Buka Authentication > Sign-in method '
              'lalu aktifkan Email/Password.';
        }
        if (upperDetail.contains('OPERATION_NOT_ALLOWED')) {
          return 'Metode login email/password belum diaktifkan di Firebase Console.';
        }
        if (upperDetail.contains('NETWORK') ||
            upperDetail.contains('UNABLE TO RESOLVE HOST')) {
          return 'Jaringan bermasalah. Periksa koneksi internet Anda.';
        }
        if (detail != null && detail.trim().isNotEmpty) {
          return 'Terjadi kesalahan autentikasi ($code): ${detail.trim()}';
        }
        return 'Terjadi kesalahan autentikasi ($code). Silakan coba lagi.';
    }
  }

  @override
  String toString() => message;
}
