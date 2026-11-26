import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_theme.dart';

/// Komponen UI bersama yang meniru desain referensi (App.tsx + index.css).

// ---------------------------------------------------------------------------
// Handle & judul sheet
// ---------------------------------------------------------------------------

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        margin: const EdgeInsets.only(bottom: 17),
        decoration: BoxDecoration(
          color: AppColors.textMuted.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}

/// Kotak ikon kecil bergaya outline (ikon heading sheet, tombol tutup, dll).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize = 22,
    this.radius = 13,
    this.color = AppColors.indigoLight,
    this.background,
    this.borderColor,
    this.onTap,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;
  final Color color;
  final Color? background;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: background ?? AppColors.primary.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? AppColors.indigoSoft.withValues(alpha: 0.28)),
    );
    final child = SizedBox(
      width: size,
      height: size,
      child: Icon(icon, size: iconSize, color: color),
    );
    if (onTap == null) return DecoratedBox(decoration: decoration, child: child);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: decoration,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: child,
        ),
      ),
    );
  }
}

/// Heading sheet: ikon + judul + subjudul + tombol tutup.
class SheetHeading extends StatelessWidget {
  const SheetHeading({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onClose,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconTile(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.5),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        IconTile(
          icon: Icons.close_rounded,
          size: 36,
          iconSize: 18,
          radius: 10,
          color: AppColors.textSecondary,
          background: AppColors.surface,
          borderColor: AppColors.border,
          onTap: onClose ?? () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab tersegmentasi (AI Cepat | Scan Struk | Manual | Transfer)
// ---------------------------------------------------------------------------

class SegmentedTabItem {
  const SegmentedTabItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.controller, required this.items});

  final TabController controller;
  final List<SegmentedTabItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.tabsBg,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.tabsBorder),
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: _SegmentButton(
                    item: items[i],
                    selected: controller.index == i,
                    onTap: () => controller.animateTo(i),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({required this.item, required this.selected, required this.onTap});

  final SegmentedTabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.indigoPale : AppColors.textMuted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          color: selected ? AppColors.primary.withValues(alpha: 0.18) : Colors.transparent,
          border: Border.all(
            color: selected ? AppColors.primary.withValues(alpha: 0.34) : Colors.transparent,
          ),
          boxShadow: selected
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tile aksi scan (Ambil Foto Struk / Pilih dari Galeri)
// ---------------------------------------------------------------------------

class ScanActionTile extends StatelessWidget {
  const ScanActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: primary ? AppColors.primary : AppColors.border),
      color: primary ? null : AppColors.cardAlt,
      gradient: primary
          ? LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [AppColors.primary.withValues(alpha: 0.19), AppColors.cardAlt],
            )
          : null,
      boxShadow: primary
          ? [
              BoxShadow(color: AppColors.primary.withValues(alpha: 0.14), blurRadius: 25),
              BoxShadow(color: AppColors.primary.withValues(alpha: 0.07), spreadRadius: 3),
            ]
          : null,
    );
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 76,
        decoration: decoration,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: primary ? AppColors.primary.withValues(alpha: 0.22) : AppColors.iconTile,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: primary ? AppColors.indigoPale : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFF8FAFC),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: primary ? AppColors.indigoPale : AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu "Hasil Scan Terakhir"
// ---------------------------------------------------------------------------

class ReceiptThumbnail extends StatelessWidget {
  const ReceiptThumbnail({super.key, this.bytes});

  /// Foto struk hasil kompres. Bila kosong, tampil ilustrasi kertas struk.
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 116,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFF3A485E)),
              ),
              child: bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.memory(bytes!, fit: BoxFit.cover, gaplessPlayback: true),
                    )
                  : Transform.rotate(angle: -0.026, child: const _MiniPaper()),
            ),
          ),
          Positioned(
            right: 3,
            bottom: 3,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.income,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardDeep, width: 2),
              ),
              child: const Icon(Icons.check_rounded, size: 12, color: AppColors.emeraldDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPaper extends StatelessWidget {
  const _MiniPaper();

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontSize: 5.5, color: Color(0xFF374151));
    Widget row(String a, String b) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(a, style: mono), Text(b, style: mono)],
        );
    const dash = Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Divider(height: 1, thickness: 1, color: Color(0xFF9CA3AF)),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      color: const Color(0xFFE8E5DF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'STRUK',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Color(0xFFDC2626)),
          ),
          dash,
          row('ITEM 1', '...'),
          row('ITEM 2', '...'),
          row('ITEM 3', '...'),
          dash,
          const Text(
            'TOTAL',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 6.5, fontWeight: FontWeight.w800, color: Color(0xFF374151)),
          ),
        ],
      ),
    );
  }
}

/// Kotak nilai hasil ekstraksi (Merchant / Total / Kategori / Dompet).
class ExtractedFieldBox extends StatelessWidget {
  const ExtractedFieldBox({super.key, required this.label, required this.value, this.amount = false});

  final String label;
  final String value;
  final bool amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.fieldBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: amount
                ? AppTheme.money(size: 13, color: const Color(0xFFF8FAFC))
                : const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFE2E8F0),
                  ),
          ),
        ],
      ),
    );
  }
}

class LastScanCard extends StatelessWidget {
  const LastScanCard({
    super.key,
    required this.merchant,
    required this.total,
    required this.category,
    required this.wallet,
    required this.onEdit,
    required this.onSave,
    this.bytes,
    this.saving = false,
    this.statusText = 'Berhasil dipindai • Baru saja',
  });

  final String merchant;
  final String total;
  final String category;
  final String wallet;
  final Uint8List? bytes;
  final bool saving;
  final String statusText;
  final VoidCallback onEdit;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.cardDeep,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hasil Scan Terakhir',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      statusText,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.income),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.indigoSoft,
                  minimumSize: const Size(48, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ReceiptThumbnail(bytes: bytes),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: ExtractedFieldBox(label: 'Merchant', value: merchant)),
                        const SizedBox(width: 6),
                        Expanded(child: ExtractedFieldBox(label: 'Total', value: total, amount: true)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: ExtractedFieldBox(label: 'Kategori', value: category)),
                        const SizedBox(width: 6),
                        Expanded(child: ExtractedFieldBox(label: 'Dompet', value: wallet)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          EmeraldSaveButton(label: 'Simpan Transaksi', loading: saving, onPressed: onSave),
        ],
      ),
    );
  }
}

/// Tombol simpan Emerald dengan teks gelap dan lingkaran centang.
class EmeraldSaveButton extends StatelessWidget {
  const EmeraldSaveButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.income,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.income.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: loading ? null : onPressed,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.emeraldDark),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: AppColors.emeraldDark,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_rounded, size: 14, color: AppColors.income),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emeraldDark,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Banner info (indigo)
// ---------------------------------------------------------------------------

class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.text, this.icon = Icons.auto_awesome});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.indigoSoft, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tombol tengah (+) bergradien Indigo -> Emerald
// ---------------------------------------------------------------------------

class GradientFab extends StatelessWidget {
  const GradientFab({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tambah transaksi',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.background, width: 4),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: const Center(child: Icon(Icons.add_rounded, size: 28, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Komponen halaman (Home, Transaksi, Anggaran, AI Insight)
// ---------------------------------------------------------------------------

/// Header halaman: eyebrow kecil berwarna indigo, judul, dan aksi di kanan.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.actions = const [],
    this.titleSize = 22,
  });

  final String eyebrow;
  final String title;
  final List<Widget> actions;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          actions[i],
        ],
      ],
    );
  }
}

/// Tombol ikon persegi membulat (cari, filter, tambah, notifikasi).
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final button = IconTile(
      icon: icon,
      size: 42,
      iconSize: 20,
      radius: 12,
      color: active ? AppColors.indigoPale : const Color(0xFFCBD5E1),
      background: active ? AppColors.primary.withValues(alpha: 0.18) : AppColors.surface,
      borderColor: active ? AppColors.primary : AppColors.border,
      onTap: onTap,
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Ikon kategori dengan latar tint (ikon transaksi, anggaran, insight).
class ToneIcon extends StatelessWidget {
  const ToneIcon({super.key, required this.icon, required this.color, this.size = 38, this.radius = 11});

  final IconData icon;
  final Color color;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}

/// Pil filter horizontal (Semua / Pengeluaran / Pemasukan / Transfer).
class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: 36,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lencana kecil berwarna (mis. "Piutang • Jatuh tempo 20 Nov", "Dibuat AI").
class TintBadge extends StatelessWidget {
  const TintBadge({super.key, required this.text, required this.color, this.icon, this.fontSize = 10.5});

  final String text;
  final Color color;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: fontSize + 2, color: color), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar progres tipis. Tanpa [color], memakai gradien indigo ke emerald.
class SlimProgress extends StatelessWidget {
  const SlimProgress({super.key, required this.value, this.color, this.height = 6, this.track});

  final double value;
  final Color? color;
  final double height;
  final Color? track;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: track ?? AppColors.background.withValues(alpha: 0.55))),
            FractionallySizedBox(
              widthFactor: v,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  gradient: color == null
                      ? const LinearGradient(colors: [AppColors.indigoSoft, AppColors.emeraldLight])
                      : null,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu statistik kecil: ikon bertint + label + nilai (Pemasukan / Pengeluaran / Total Piutang).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          ToneIcon(icon: icon, color: color, size: 34, radius: 10),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: AppTheme.money(size: 13.5, weight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
