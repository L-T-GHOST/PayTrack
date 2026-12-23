import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/api_models.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/credit_score_bar.dart';
import '../widgets/revenue_trend_chart.dart';
import '../widgets/paytrack_app_bar.dart';

enum _InsightsPeriod { week, month, year, custom }

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  ApiInsights? _insights;
  bool _loading = true;
  String? _error;
  _InsightsPeriod _period = _InsightsPeriod.week;
  DateTimeRange? _customRange;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int get _daysForPeriod => switch (_period) {
    _InsightsPeriod.week => 7,
    _InsightsPeriod.month => 30,
    _InsightsPeriod.year => 365,
    _InsightsPeriod.custom => _customRange != null
        ? _customRange!.end.difference(_customRange!.start).inDays + 1
        : 7,
  };

  String get _periodLabel => switch (_period) {
    _InsightsPeriod.week => 'Past 7 days',
    _InsightsPeriod.month => 'Past 1 month',
    _InsightsPeriod.year => 'Past 1 year',
    _InsightsPeriod.custom => _customRange != null
        ? '${DateFormat('d MMM yyyy').format(_customRange!.start)} - ${DateFormat('d MMM yyyy').format(_customRange!.end)}'
        : 'Custom range',
  };

  String get _chartSectionTitle => switch (_period) {
    _InsightsPeriod.week => '7-DAY REVENUE',
    _InsightsPeriod.month => '30-DAY REVENUE',
    _InsightsPeriod.year => '1-YEAR REVENUE',
    _InsightsPeriod.custom => 'PERIOD REVENUE',
  };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.fetchInsights(
        days: _daysForPeriod,
        startDate: _period == _InsightsPeriod.custom ? _customRange?.start : null,
        endDate: _period == _InsightsPeriod.custom ? _customRange?.end : null,
      );
      if (!mounted) return;
      setState(() {
        _insights = data;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _customRange ?? DateTimeRange(
        start: now.subtract(const Duration(days: 14)),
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
        _period = _InsightsPeriod.custom;
        _customRange = picked;
      });
      _load();
    }
  }

  void _selectPeriod(_InsightsPeriod p) {
    if (p == _InsightsPeriod.custom) {
      _pickCustomRange();
    } else {
      setState(() {
        _period = p;
        _customRange = null;
      });
      _load();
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

  Widget _buildError() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const SizedBox(height: 60),
      const Icon(Icons.wifi_off_rounded, color: AppColors.textTertiary, size: 48),
      const SizedBox(height: 16),
      const Text('Could not load insights', style: AppTextStyles.h2, textAlign: TextAlign.center),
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

  Widget _buildContent() {
    final d = _insights!;
    final trendValues = d.revenueTrendNormalized;
    final dayLabels = d.dayLabels;

    // Dynamically calculate Health / Credit Score
    final int score;
    final String headline;
    final String rating;
    if (d.transactionCount == 0) {
      score = 700;
      headline = 'Baseline Standing · Ready to Record';
      rating = 'Ready';
    } else {
      final calc = (620 + (d.collectionRate * 180) + (d.transactionCount > 10 ? 80 : d.transactionCount * 8)).round();
      score = calc.clamp(300, 900);
      if (score >= 800) {
        headline = 'Excellent Commercial Standing';
        rating = 'Excellent';
      } else if (score >= 720) {
        headline = 'Strong Business Activity';
        rating = 'Strong';
      } else {
        headline = 'Consistent Cash Flow In Progress';
        rating = 'Active';
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const PayTrackAppBar(),
        const SizedBox(height: 20),
        const Text('Business insights', style: AppTextStyles.h1),
        const SizedBox(height: 4),
        Text(_periodLabel, style: AppTextStyles.bodyMuted),
        const SizedBox(height: 16),
        _PeriodSelector(
          selected: _period,
          onSelected: _selectPeriod,
        ),
        if (_period == _InsightsPeriod.custom && _customRange != null) ...[
          const SizedBox(height: 12),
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
                    const Icon(Icons.calendar_month_rounded, size: 16, color: AppColors.gold),
                    const SizedBox(width: 8),
                    Text(
                      '${DateFormat('d MMM yyyy').format(_customRange!.start)} – ${DateFormat('d MMM yyyy').format(_customRange!.end)}',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.gold, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => _selectPeriod(_InsightsPeriod.week),
                  child: const Icon(Icons.close_rounded, size: 18, color: AppColors.gold),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(CurrencyFormatter.format(d.totalRevenue), style: AppTextStyles.hero),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    d.revenueChangePercent >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    color: d.revenueChangePercent >= 0 ? AppColors.green : AppColors.red,
                    size: 16,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${d.revenueChangePercent.abs().round()}%',
                    style: TextStyle(
                      color: d.revenueChangePercent >= 0 ? AppColors.green : AppColors.red,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(_chartSectionTitle, style: AppTextStyles.caption),
        const SizedBox(height: 14),
        trendValues.isNotEmpty
            ? RevenueTrendChart(
                values: trendValues,
                labels: dayLabels.length >= trendValues.length
                    ? dayLabels.sublist(dayLabels.length - trendValues.length)
                    : dayLabels,
              )
            : const AppCard(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No revenue data for this period', style: AppTextStyles.bodyMuted),
                ),
              ),
        const SizedBox(height: 24),
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatBlock(
                      label: 'Collection rate',
                      value: '${(d.collectionRate * 100).round()}%',
                      valueColor: AppColors.green,
                    ),
                  ),
                  Expanded(
                    child: _StatBlock(
                      label: 'Pending',
                      value: CurrencyFormatter.format(d.pendingAmount),
                      valueColor: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _StatBlock(
                      label: 'Transactions',
                      value: '${d.transactionCount}',
                    ),
                  ),
                  Expanded(
                    child: _StatBlock(
                      label: 'Top product',
                      value: d.topProduct ?? '—',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('PAYTRACK CREDIT INTELLIGENCE', style: AppTextStyles.caption),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                rating.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$score', style: AppTextStyles.hero),
                  const SizedBox(width: 8),
                  const Text('/ 900', style: AppTextStyles.bodyMuted),
                ],
              ),
              const SizedBox(height: 4),
              Text(headline, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              CreditScoreBar(score: score, min: 300, max: 900),
              const SizedBox(height: 16),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 14),
              const _IntelligenceFactorRow(
                icon: Icons.sync_rounded,
                label: 'Payment consistency',
                value: 'Automatic UPI Reconciliation',
              ),
              const SizedBox(height: 10),
              _IntelligenceFactorRow(
                icon: Icons.verified_user_outlined,
                label: 'Collection discipline',
                value: '${(d.collectionRate * 100).round()}% Collection Rate',
              ),
              const SizedBox(height: 10),
              const _IntelligenceFactorRow(
                icon: Icons.storage_rounded,
                label: 'Audit trail',
                value: 'On-Device Zero-Leak Storage',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final _InsightsPeriod selected;
  final ValueChanged<_InsightsPeriod> onSelected;

  const _PeriodSelector({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    const items = [
      (_InsightsPeriod.week, '7 Days'),
      (_InsightsPeriod.month, '1 Month'),
      (_InsightsPeriod.year, '1 Year'),
      (_InsightsPeriod.custom, 'Calendar 📅'),
    ];

    return Row(
      children: items.map((it) {
        final isSelected = selected == it.$1;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => onSelected(it.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.gold : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.gold : AppColors.border,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  it.$2,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? Colors.black : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _IntelligenceFactorRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _IntelligenceFactorRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.gold),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.small.copyWith(color: AppColors.textSecondary)),
        const Spacer(),
        Text(
          value,
          style: AppTextStyles.small.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _StatBlock extends StatelessWidget {
  final String label, value;
  final Color valueColor;

  const _StatBlock({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.toUpperCase(), style: AppTextStyles.caption),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: valueColor)),
    ],
  );
}
