import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Format Rupiah: `Rp 1.250.000`.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _full = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _plain = NumberFormat.decimalPattern('id_ID');

  static String format(num value) {
    final rounded = value.round();
    if (rounded < 0) {
      return '-${_full.format(rounded.abs())}';
    }
    return _full.format(rounded);
  }

  /// Format ringkas untuk ruang sempit: Rp 1,2 jt / Rp 350 rb.
  static String compact(num value) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1000000000) {
      return '${sign}Rp ${_trim(abs / 1000000000)} M';
    }
    if (abs >= 1000000) {
      return '${sign}Rp ${_trim(abs / 1000000)} jt';
    }
    if (abs >= 1000) {
      return '${sign}Rp ${_trim(abs / 1000)} rb';
    }
    return '${sign}Rp ${abs.round()}';
  }

  static String _trim(double v) {
    final fixed = v.toStringAsFixed(1);
    final text = fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
    return text.replaceAll('.', ',');
  }

  /// Angka tanpa simbol, dengan pemisah ribuan titik: 1.250.000.
  static String plain(num value) => _plain.format(value.round());

  /// Ambil nilai integer dari teks yang berisi pemisah ribuan.
  static double parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return double.tryParse(digits) ?? 0;
  }
}

/// Memformat input angka secara langsung menjadi pemisah ribuan titik.
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final formatted = CurrencyFormatter.plain(double.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
