import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import 'status_badge.dart';

/// A single row in the Ledger / Recent activity lists:
/// name + product item info + status badge + time on the left, amount (and due, if
/// partial) on the right.
class TransactionTile extends StatelessWidget {
  final AppTransaction tx;
  final VoidCallback? onTap;
  final bool showDivider;

  const TransactionTile({
    super.key,
    required this.tx,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasItem = tx.item != null && tx.item!.trim().isNotEmpty;
    final itemText = hasItem
        ? (tx.quantity != null && tx.quantity! > 1
            ? '${tx.item} (Qty: ${tx.quantity})'
            : tx.item!)
        : null;

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.name,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (itemText != null && itemText != tx.name) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.shopping_bag_outlined, size: 13, color: AppColors.gold),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          itemText,
                          style: AppTextStyles.small.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 5),
                Row(
                  children: [
                    StatusBadge(status: tx.status),
                    const SizedBox(width: 8),
                    Text('· ${tx.time}', style: AppTextStyles.small),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(tx.amount),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
              ),
              if (tx.dueAmount != null) ...[
                const SizedBox(height: 3),
                Text(
                  '${CurrencyFormatter.format(tx.dueAmount!)} due',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.amber, fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final content = Container(
      decoration: showDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.divider, width: 1)),
            )
          : null,
      child: row,
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}
