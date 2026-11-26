import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Indeks tab aktif pada navigasi bawah (0 Home, 1 Transaksi, 2 Anggaran & Utang, 3 AI Insight).
final shellIndexProvider = StateProvider<int>((ref) => 0);
