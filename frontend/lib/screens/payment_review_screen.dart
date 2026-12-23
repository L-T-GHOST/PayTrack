import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/api_models.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/custom_button.dart';

class PaymentReviewScreen extends StatefulWidget {
  final ApiPayment payment;
  final List<ApiTransaction> pendingTransactions;
  const PaymentReviewScreen(
      {super.key, required this.payment, required this.pendingTransactions});

  @override
  State<PaymentReviewScreen> createState() => _PaymentReviewScreenState();
}

class _PaymentReviewScreenState extends State<PaymentReviewScreen> {
  int? _selectedIndex;
  bool _submitting = false;

  Future<void> _confirm() async {
    if (_selectedIndex == null) return;
    setState(() => _submitting = true);

    final options = widget.pendingTransactions;
    // "None of these" is the sentinel option at index == options.length
    final isSkip = _selectedIndex == options.length;
    final selectedTransactionId =
        isSkip ? null : options[_selectedIndex!].transactionId;

    try {
      // ✅ FIXED: Call PATCH /payments/{id}/match to link the EXISTING payment
      // to the selected transaction — instead of creating a duplicate payment.
      await ApiService.linkPayment(
        paymentId: widget.payment.paymentId,
        transactionId: selectedTransactionId,
      );
      if (!mounted) return;
      final msg = isSkip
          ? 'Payment marked as reviewed (no match).'
          : 'Transaction marked as PAID!';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
      // Pass `true` so the caller knows to refresh the ledger.
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.message}')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.pendingTransactions;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
          child: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(children: [
              GestureDetector(
                  onTap: () => Navigator.of(context).pop(false),
                  child: const Icon(Icons.arrow_back_rounded,
                      color: AppColors.textPrimary)),
              const SizedBox(width: 16),
              const Text('PAYMENT REVIEW',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.0)),
            ])),
        const Divider(height: 1, color: AppColors.divider),
        Expanded(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                children: [
              const Row(children: [
                Icon(Icons.warning_rounded, color: AppColors.red, size: 18),
                SizedBox(width: 8),
                Text('NEEDS YOUR ATTENTION',
                    style: TextStyle(
                        color: AppColors.red,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        letterSpacing: 0.5))
              ]),
              const SizedBox(height: 14),
              Text(CurrencyFormatter.format(widget.payment.amount),
                  style: AppTextStyles.heroLarge),
              const SizedBox(height: 6),
              // Show raw SMS source if available
              if (widget.payment.rawMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    widget.payment.rawMessage!,
                    style: AppTextStyles.small
                        .copyWith(fontFamily: 'monospace'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'received · ${DateFormat("d MMM, h:mm a").format(widget.payment.timestamp.toLocal())}. Which transaction does this belong to?',
                style: AppTextStyles.bodyMuted,
              ),
              const SizedBox(height: 24),
              if (options.isEmpty) ...[
                const AppCard(
                    child: Center(
                        child: Text('No pending transactions to match',
                            style: AppTextStyles.bodyMuted))),
              ] else ...[
                for (int i = 0; i < options.length; i++) ...[
                  _MatchTile(
                      title: options[i].customerName?.isNotEmpty == true
                          ? options[i].customerName!
                          : options[i].item,
                      subtitle:
                          '${options[i].item} x${options[i].quantity} · ${DateFormat("d MMM, h:mm a").format(options[i].createdAt.toLocal())}',
                      amount: CurrencyFormatter.format(options[i].amount),
                      selected: _selectedIndex == i,
                      onTap: () => setState(() => _selectedIndex = i)),
                  const SizedBox(height: 10),
                ],
              ],
              _MatchTile(
                  title: 'None of these — leave unmatched',
                  subtitle: null,
                  amount: null,
                  selected: _selectedIndex == options.length,
                  onTap: () => setState(() => _selectedIndex = options.length)),
            ])),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: _submitting
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.gold))
                : PrimaryButton(
                    label: 'Confirm match',
                    enabled: _selectedIndex != null,
                    onPressed: _selectedIndex == null ? null : _confirm)),
      ])),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final String title;
  final String? subtitle, amount;
  final bool selected;
  final VoidCallback onTap;
  const _MatchTile(
      {required this.title,
      required this.subtitle,
      required this.amount,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.gold : AppColors.border,
        child: Row(children: [
          Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: selected
                          ? AppColors.gold
                          : AppColors.textTertiary,
                      width: 2)),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                          color: AppColors.gold, shape: BoxShape.circle))
                  : null),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.w700)),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: AppTextStyles.small)
                ],
              ])),
          if (amount != null)
            Text(amount!,
                style:
                    AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        ]));
  }
}
