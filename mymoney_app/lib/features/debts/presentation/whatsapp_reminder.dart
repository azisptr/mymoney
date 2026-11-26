import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../data/debt_models.dart';

/// Normalisasi nomor ke format internasional Indonesia tanpa tanda `+` (mis. 62812...).
/// Mengembalikan `null` bila nomor tidak valid.
String? normalizeIndonesianPhone(String? raw) {
  if (raw == null) return null;
  var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  if (digits.startsWith('62')) {
    // sudah internasional
  } else if (digits.startsWith('0')) {
    digits = '62${digits.substring(1)}';
  } else if (digits.startsWith('8')) {
    digits = '62$digits';
  } else {
    return null;
  }
  return (digits.length >= 10 && digits.length <= 15) ? digits : null;
}

/// Pesan pengingat yang sopan dalam Bahasa Indonesia.
String buildReminderMessage(DebtItem debt, {String? senderName}) {
  final buffer = StringBuffer()
    ..writeln('Halo ${debt.personName}, semoga kabarnya baik ya 🙏')
    ..writeln()
    ..write('Izin mengingatkan dengan baik-baik, ada sisa pinjaman sebesar ')
    ..write(CurrencyFormatter.format(debt.remainingAmount));
  if (debt.dueDate != null) {
    buffer.write(' yang jatuh tempo pada ${DateFormatter.dateOnly(debt.dueDate!)}');
  }
  buffer
    ..writeln('.')
    ..writeln()
    ..writeln('Kalau sudah ada rezekinya, boleh dibantu ditransfer ya. '
        'Kalau butuh waktu atau mau dicicil, kabari saja, tidak masalah.')
    ..writeln()
    ..write('Terima kasih banyak 🙏');
  if (senderName != null && senderName.trim().isNotEmpty) {
    buffer
      ..writeln()
      ..write(senderName.trim());
  }
  return buffer.toString();
}

/// Buka WhatsApp dengan pesan terisi. Mengembalikan `false` bila gagal dibuka.
Future<bool> sendWhatsAppReminder(DebtItem debt, {String? senderName}) async {
  final phone = normalizeIndonesianPhone(debt.personPhone);
  if (phone == null) return false;
  final uri = Uri.parse('https://wa.me/$phone').replace(
    queryParameters: {'text': buildReminderMessage(debt, senderName: senderName)},
  );
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
