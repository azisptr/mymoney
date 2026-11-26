import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/design_widgets.dart';
import '../../data/transaction_models.dart';

/// Satu baris transaksi (ikon bertint, judul, dompet • jam, nominal).
class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.item, this.onTap, this.showDate = false});

  final TransactionItem item;
  final VoidCallback? onTap;

  /// Tampilkan tanggal (untuk daftar ringkas di beranda); riwayat sudah dikelompokkan per hari.
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final isTransfer = item.type == TransactionType.transfer;
    final isIncome = item.type == TransactionType.income;

    final Color accent;
    final IconData icon;
    if (isTransfer) {
      accent = AppColors.indigoLight;
      icon = Icons.swap_horiz_rounded;
    } else {
      accent = AppColors.fromHex(item.category?.colorHex);
      icon = IconMapper.byName(item.category?.icon);
    }

    final amountColor = isTransfer
        ? AppColors.textPrimary
        : (isIncome ? AppColors.emeraldLight : AppColors.textPrimary);
    final prefix = isTransfer ? '' : (isIncome ? '+' : '-');

    final subtitleParts = <String>[
      if (item.wallet != null) item.wallet!.name,
      showDate ? DateFormatter.day(item.transactionDate) : DateFormatter.time(item.transactionDate),
    ];

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Row(
          children: [
            ToneIcon(icon: icon, color: accent),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (item.isAiGenerated) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.auto_awesome, size: 12, color: AppColors.indigoSoft),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitleParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$prefix${CurrencyFormatter.format(item.amount)}',
              style: AppTheme.money(size: 13, weight: FontWeight.w700, color: amountColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu berisi beberapa transaksi dengan garis pemisah (gaya desain).
class TransactionListCard extends StatelessWidget {
  const TransactionListCard({
    super.key,
    required this.items,
    this.showDate = false,
    this.onTapItem,
  });

  final List<TransactionItem> items;
  final bool showDate;
  final void Function(TransactionItem item)? onTapItem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.rowDivider),
            TransactionTile(
              item: items[i],
              showDate: showDate,
              onTap: onTapItem == null ? null : () => onTapItem!(items[i]),
            ),
          ],
        ],
      ),
    );
  }
}
