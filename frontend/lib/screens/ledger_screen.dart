import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/api_models.dart';
import '../models/transaction.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/paytrack_app_bar.dart';
import 'payment_review_screen.dart';

enum _Filter { all, paid, pending }
enum _DatePreset { all, today, yesterday, last7Days, last30Days, custom }

/// Tab 1 — "Ledger": searchable, date-filterable, grouped transaction list, with
/// support for date ranges, calendar picker, and unmatched payment reviews.
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  List<ApiTransaction> _rawTxns = [];
  List<AppTransaction> _items = [];
  List<ApiPayment> _unmatchedPayments = [];
  _Filter _filter = _Filter.all;
  _DatePreset _datePreset = _DatePreset.all;
  DateTimeRange? _customDateRange;
  String _query = '';
  bool _loading = true;
  String? _error;

  double get _total => _filtered.fold(0, (sum, t) => sum + t.amount);

  bool _matchesDateFilter(AppTransaction t) {
    if (t.createdAt == null) return true;
    final dt = t.createdAt!;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (_datePreset) {
      case _DatePreset.all:
        return true;
      case _DatePreset.today:
        return !dt.isBefore(todayStart) && !dt.isAfter(todayEnd);
      case _DatePreset.yesterday:
        final yStart = todayStart.subtract(const Duration(days: 1));
        final yEnd = todayStart.subtract(const Duration(seconds: 1));
        return !dt.isBefore(yStart) && !dt.isAfter(yEnd);
      case _DatePreset.last7Days:
        final sevenStart = todayStart.subtract(const Duration(days: 6));
        return !dt.isBefore(sevenStart) && !dt.isAfter(todayEnd);
      case _DatePreset.last30Days:
        final thirtyStart = todayStart.subtract(const Duration(days: 29));
        return !dt.isBefore(thirtyStart) && !dt.isAfter(todayEnd);
      case _DatePreset.custom:
        if (_customDateRange == null) return true;
        final cStart = DateTime(_customDateRange!.start.year, _customDateRange!.start.month, _customDateRange!.start.day);
        final cEnd = DateTime(_customDateRange!.end.year, _customDateRange!.end.month, _customDateRange!.end.day, 23, 59, 59);
        return !dt.isBefore(cStart) && !dt.isAfter(cEnd);
    }
  }

  bool _matchesQuery(AppTransaction t) {
    if (_query.trim().isEmpty) return true;
    final q = _query.toLowerCase().trim();
    if (t.name.toLowerCase().contains(q)) return true;
    if (t.item != null && t.item!.toLowerCase().contains(q)) return true;
    if (t.createdAt != null) {
      final dt = t.createdAt!;
      final group = _getDateGroupHeader(dt).toLowerCase();
      if (group.contains(q)) return true;
      final formatted = DateFormat('d MMM yyyy').format(dt).toLowerCase();
      if (formatted.contains(q)) return true;
      final numDate = DateFormat('dd/MM/yyyy').format(dt);
      if (numDate.contains(q)) return true;
    }
    return false;
  }

  List<AppTransaction> get _filtered {
    return _items.where((t) {
      final matchesStatus = switch (_filter) {
        _Filter.all => true,
        _Filter.paid => t.status == PaymentStatus.paid,
        _Filter.pending => t.status == PaymentStatus.pending,
      };
      return matchesStatus && _matchesDateFilter(t) && _matchesQuery(t);
    }).toList();
  }

  String _getDateGroupHeader(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final txDate = DateTime(dt.year, dt.month, dt.day);

    if (txDate.isAtSameMomentAs(today)) {
      return 'Today';
    } else if (txDate.isAtSameMomentAs(yesterday)) {
      return 'Yesterday';
    } else {
      // Formatted as requested: "16 Dec 2026"
      return DateFormat('d MMM yyyy').format(dt);
    }
  }

  Map<String, List<AppTransaction>> get _groupedTransactions {
    final filtered = _filtered;
    final Map<String, List<AppTransaction>> groups = {};
    for (final t in filtered) {
      final dt = t.createdAt ?? DateTime.now();
      final header = _getDateGroupHeader(dt);
      groups.putIfAbsent(header, () => []).add(t);
    }
    for (final key in groups.keys) {
      groups[key]!.sort((a, b) {
        if (a.createdAt != null && b.createdAt != null) {
          return b.createdAt!.compareTo(a.createdAt!);
        }
        return 0;
      });
    }
    return groups;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.fetchTransactions(),
        ApiService.fetchPayments(),
      ]);
      final txns = results[0] as List<ApiTransaction>;
      final payments = results[1] as List<ApiPayment>;
      if (!mounted) return;
      setState(() {
        _rawTxns = txns;
        _items = txns.map((t) => t.toAppTransaction()).toList();
        _unmatchedPayments = payments.where((p) => p.needsReview).toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _openPaymentReview(ApiPayment payment) async {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PaymentReviewScreen(
          payment: payment,
          pendingTransactions: _rawTxns.where((t) => t.status == 'PENDING').toList(),
        ),
      ),
    );
    if (confirmed == true && mounted) {
      _load();
    }
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _customDateRange ?? DateTimeRange(
        start: now.subtract(const Duration(days: 7)),
        end: now,
      ),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: AppColors.background,
            colorScheme: const ColorScheme.dark(
              primary: AppColors.gold,
              onPrimary: Colors.black,
              surface: AppColors.surfaceElevated,
              onSurface: AppColors.textPrimary,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: AppColors.surfaceElevated,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _datePreset = _DatePreset.custom;
        _customDateRange = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          backgroundColor: AppColors.surfaceElevated,
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
              : _error != null
                  ? _buildError()
                  : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildError() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),
        const Icon(Icons.wifi_off_rounded, color: AppColors.textTertiary, size: 48),
        const SizedBox(height: 16),
        const Text('Could not load transactions', style: AppTextStyles.h2, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(_error!, style: AppTextStyles.small, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Center(
          child: TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, color: AppColors.gold),
            label: const Text('Retry', style: TextStyle(color: AppColors.gold)),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    final grouped = _groupedTransactions;
    final totalCount = _filtered.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const PayTrackAppBar(),
        const SizedBox(height: 20),
        const Text('Ledger', style: AppTextStyles.h1),
        const SizedBox(height: 4),
        Text(
          '$totalCount transactions · ${CurrencyFormatter.format(_total)} total',
          style: AppTextStyles.bodyMuted,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SearchField(onChanged: (v) => setState(() => _query = v)),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: _pickCustomDateRange,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _datePreset == _DatePreset.custom ? AppColors.gold : AppColors.inputFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _datePreset == _DatePreset.custom ? AppColors.gold : AppColors.border,
                  ),
                ),
                child: Icon(
                  Icons.calendar_month_rounded,
                  color: _datePreset == _DatePreset.custom ? Colors.black : AppColors.gold,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _DateFilterChips(
          selected: _datePreset,
          onSelected: (p) {
            if (p == _DatePreset.custom) {
              _pickCustomDateRange();
            } else {
              setState(() {
                _datePreset = p;
                _customDateRange = null;
              });
            }
          },
        ),
        const SizedBox(height: 8),
        _StatusFilterChips(
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
        ),
        if (_datePreset == _DatePreset.custom && _customDateRange != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.date_range_rounded, size: 16, color: AppColors.gold),
                    const SizedBox(width: 8),
                    Text(
                      '${DateFormat('d MMM yyyy').format(_customDateRange!.start)} - ${DateFormat('d MMM yyyy').format(_customDateRange!.end)}',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.gold, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => setState(() {
                    _datePreset = _DatePreset.all;
                    _customDateRange = null;
                  }),
                  child: const Icon(Icons.close_rounded, size: 18, color: AppColors.gold),
                ),
              ],
            ),
          ),
        ],
        if (_unmatchedPayments.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final p in _unmatchedPayments)
            _AttentionBanner(payment: p, onTap: () => _openPaymentReview(p)),
        ],
        const SizedBox(height: 16),
        if (grouped.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Column(
                children: [
                  const Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textTertiary),
                  const SizedBox(height: 12),
                  Text(
                    _items.isEmpty ? 'No transactions yet' : 'No transactions match this filter',
                    style: AppTextStyles.h2,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _items.isEmpty
                        ? 'Sales recorded will appear here automatically.'
                        : 'Try searching a different date, customer, or product.',
                    style: AppTextStyles.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          for (final entry in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8, left: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '${entry.value.length} txns · ${CurrencyFormatter.format(entry.value.fold<double>(0, (s, t) => s + t.amount))}',
                    style: AppTextStyles.small,
                  ),
                ],
              ),
            ),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  for (int i = 0; i < entry.value.length; i++)
                    TransactionTile(
                      tx: entry.value[i],
                      showDivider: i != entry.value.length - 1,
                    ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _SearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _SearchField({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        onChanged: onChanged,
        style: AppTextStyles.body,
        cursorColor: AppColors.gold,
        decoration: const InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(Icons.search_rounded,
              color: AppColors.textTertiary, size: 20),
          hintText: 'Search customer, product or date...',
          hintStyle: AppTextStyles.bodyMuted,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _DateFilterChips extends StatelessWidget {
  final _DatePreset selected;
  final ValueChanged<_DatePreset> onSelected;

  const _DateFilterChips({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    const options = [
      (_DatePreset.all, 'All Dates'),
      (_DatePreset.today, 'Today'),
      (_DatePreset.yesterday, 'Yesterday'),
      (_DatePreset.last7Days, 'Last 7 Days'),
      (_DatePreset.last30Days, 'Last 30 Days'),
      (_DatePreset.custom, 'Pick Range...'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((opt) {
          final isSelected = selected == opt.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelected(opt.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.gold : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.gold : AppColors.border,
                  ),
                ),
                child: Text(
                  opt.$2,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.black : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatusFilterChips extends StatelessWidget {
  final _Filter selected;
  final ValueChanged<_Filter> onSelected;

  const _StatusFilterChips({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    const options = [
      (_Filter.all, 'All Status'),
      (_Filter.paid, 'Paid'),
      (_Filter.pending, 'Pending'),
    ];

    return Row(
      children: options.map((opt) {
        final isSelected = selected == opt.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => onSelected(opt.$1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.goldMuted : AppColors.inputFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.gold : AppColors.border,
                ),
              ),
              child: Text(
                opt.$2,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.gold : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AttentionBanner extends StatelessWidget {
  final ApiPayment payment;
  final VoidCallback onTap;

  const _AttentionBanner({required this.payment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.notifications_active_rounded,
                    color: AppColors.amber, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unmatched ${CurrencyFormatter.format(payment.amount)} Payment Received',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Tap to match with a pending transaction',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.amber, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
