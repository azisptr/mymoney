import 'package:flutter/material.dart';

/// Token warna MYMONEY. Disamakan dengan desain referensi (index.css):
/// Deep Slate + aksen Indigo (AI) + Emerald (pemasukan/simpan) + Coral (pengeluaran).
class AppColors {
  AppColors._();

  // --- Inti (dipakai seluruh aplikasi) ---
  static const Color background = Color(0xFF0F172A); // Deep Slate
  static const Color surface = Color(0xFF1E293B); // Slate Surface
  static const Color border = Color(0xFF334155);
  static const Color primary = Color(0xFF6366F1); // Electric Indigo (aksen & AI)
  static const Color income = Color(0xFF10B981); // Emerald
  static const Color expense = Color(0xFFF43F5E); // Soft Coral Red
  static const Color warning = Color(0xFFF59E0B); // Warm Amber

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // --- Token tambahan dari desain referensi ---
  static const Color backgroundDeep = Color(0xFF070C16); // latar halaman showcase
  static const Color sheet = Color(0xFF111C2F); // latar bottom sheet
  static const Color sheetBorder = Color(0xFF3A4860);
  static const Color cardAlt = Color(0xFF1A2639); // tile aksi scan
  static const Color cardDeep = Color(0xFF182438); // kartu "Hasil Scan Terakhir"
  static const Color fieldBg = Color(0xFF111C2E); // kotak nilai hasil ekstraksi
  static const Color tabsBg = Color(0xFF0A1424); // wadah tab / kolom input
  static const Color tabsBorder = Color(0xFF28364A);
  static const Color borderSoft = Color(0xFF2B3A50);
  static const Color iconTile = Color(0xFF243149);
  static const Color navBorder = Color(0xFF29364B);

  // Kartu konten (daftar transaksi, kartu utang, insight, dll.)
  static const Color cardSurface = Color(0xFF172235);
  static const Color cardBorder = Color(0xFF29364B);
  static const Color rowDivider = Color(0xFF263348);
  static const Color worthPill = Color(0xFF182338);
  static const Color worthPillBorder = Color(0xFF28364C);

  // Aksen terang untuk ikon & teks status
  static const Color coralSoft = Color(0xFFFB7185);
  static const Color emeraldLight = Color(0xFF34D399);
  static const Color amberSoft = Color(0xFFFBBF24);
  static const Color purple = Color(0xFFA855F7);

  static const Color indigoSoft = Color(0xFF818CF8);
  static const Color indigoLight = Color(0xFFA5B4FC);
  static const Color indigoPale = Color(0xFFC7D2FE);
  static const Color emeraldSoft = Color(0xFF6EE7B7);
  static const Color emeraldDark = Color(0xFF052E25); // teks di atas tombol Emerald

  /// rgba(2, 6, 23, 0.67) — lapisan gelap di belakang bottom sheet.
  static const Color scrim = Color(0xAB020617);

  /// Gradien merek (Indigo ke Emerald) untuk tombol tengah (+).
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, income],
  );

  /// Parse "#RRGGBB" dari backend menjadi Color. Mengembalikan [fallback] bila tidak valid.
  static Color fromHex(String? hex, {Color fallback = textMuted}) {
    if (hex == null) return fallback;
    var value = hex.replaceAll('#', '').trim();
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    if (value.length != 8 || parsed == null) return fallback;
    return Color(parsed);
  }
}
