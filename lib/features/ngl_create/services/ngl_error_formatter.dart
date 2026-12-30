import 'package:mobile/core/network/api_client.dart';

/// Maps backend / network errors to user-friendly Indonesian messages
/// for NGL design creation & updates.
String friendlyNglErrorMessage(
  Object error, {
  String fallback = 'Gagal menyimpan desain. Coba lagi sebentar.',
}) {
  if (error is ApiException) {
    final raw = error.message.trim();
    final lower = raw.toLowerCase();

    if (error.statusCode == 401 || lower == 'unauthenticated.') {
      return 'Sesi kamu sudah berakhir. Silakan masuk ulang.';
    }

    if (lower.contains('selected background type is invalid') ||
        (lower.contains('background_type') && lower.contains('invalid'))) {
      return 'Tipe background yang dipilih tidak valid.';
    }

    if (lower.contains('selected pattern template is invalid') ||
        (lower.contains('pattern_template') && lower.contains('invalid'))) {
      return 'Template yang dipilih tidak valid.';
    }

    if (lower.contains('the given data was invalid')) {
      return 'Data desain tidak valid. Periksa kembali pilihanmu.';
    }

    if (lower.contains('forbidden') ||
        lower.contains('this action is unauthorized')) {
      return 'Template ini khusus Premium.';
    }

    if (lower == 'server error' ||
        lower == 'internal server error' ||
        error.statusCode >= 500 && raw.isEmpty) {
      return fallback;
    }

    if (raw.isNotEmpty) {
      return raw;
    }
  }

  return fallback;
}
