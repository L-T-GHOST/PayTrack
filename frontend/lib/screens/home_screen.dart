import 'package:flutter/material.dart';
import '../models/api_models.dart';
import '../models/transaction.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/metric_card.dart';
import '../widgets/section_header.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/paytrack_app_bar.dart';
import 'manage_catalog_screen.dart';
import '../services/catalog_service.dart';

/// Tab 0 â€” the store dashboard: today's sales, received/pending,
/// quick actions and a recent-activity preview.
class HomeScreen extends StatefulWidget {
  final void Function(int index)? onNavigate;
  const HomeScreen({super.key, this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ApiTodaySummary? _summary;
  List<AppTransaction> _recent = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.fetchTodaySummary(),
        ApiService.fetchTransactions(),
      ]);
      final summary = results[0] as ApiTodaySummary;
      final txns = (results[1] as List<ApiTransaction>).take(3).toList();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _recent = txns.map((t) => t.toAppTransaction()).toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _error = e.message; _loading = false; });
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
                  ? _ErrorBanner(message: _error!, onRetry: _load)
                  : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final summary = _summary!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const PayTrackAppBar(),
        const SizedBox(height: 22),
        Text(_greeting(), style: AppTextStyles.bodyMuted),
        const SizedBox(height: 2),
        const Text('My Store', style: AppTextStyles.h1),
        const SizedBox(height: 20),
        _TodaysSalesCard(summary: summary),
        const SizedBox(height: 16),
        AppCard(
          onTap: () => widget.onNavigate?.call(2),
          child: const Row(
            children: [
              _GoldIconSquare(icon: Icons.add_shopping_cart_rounded),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Record a sale', style: AppTextStyles.h2),
                    SizedBox(height: 3),
                    Text(
                      'Pick items and record a sale instantly',
                      style: AppTextStyles.small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          onTap: () async {
            final catalog = await CatalogService.load();
            if (!mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ManageCatalogScreen(initial: catalog),
              ),
            );
          },
          child: const Row(
            children: [
              _SurfaceIconSquare(icon: Icons.inventory_2_outlined),
              SizedBox(width: 14),
              Expanded(
                child: Text('Manage products & prices', style: AppTextStyles.h2),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
            ],
          ),
        ),
        const SizedBox(height: 26),
        SectionHeader(
          title: 'Recent activity',
          actionLabel: 'View ledger',
          onActionTap: () => widget.onNavigate?.call(1),
        ),
        const SizedBox(height: 10),
        if (_recent.isEmpty)
          const AppCard(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('No transactions yet today', style: AppTextStyles.bodyMuted),
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (int i = 0; i < _recent.length; i++)
                  TransactionTile(tx: _recent[i], showDivider: i != _recent.length - 1),
              ],
            ),
          ),
      ],
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),
        const Icon(Icons.wifi_off_rounded, color: AppColors.textTertiary, size: 48),
        const SizedBox(height: 16),
        const Text('Could not load data', style: AppTextStyles.h2, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, style: AppTextStyles.small, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Center(
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: AppColors.gold),
            label: const Text('Retry', style: TextStyle(color: AppColors.gold)),
          ),
        ),
      ],
    );
  }
}

class _TodaysSalesCard extends StatelessWidget {
  final ApiTodaySummary summary;
  const _TodaysSalesCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final pct = summary.collectedPercent;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("TODAY'S SALES", style: AppTextStyles.caption),
              Text(
                '${(pct * 100).round()}% collected',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(summary.totalPaidAmount + summary.totalPendingAmount),
            style: AppTextStyles.hero,
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: AppColors.divider,
              valueColor: const AlwaysStoppedAnimation(AppColors.gold),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: MetricPill(
                  child: MetricBlock(
                    icon: Icons.south_west_rounded,
                    label: 'Received',
                    value: CurrencyFormatter.format(summary.totalPaidAmount),
                    valueColor: AppColors.green,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MetricPill(
                  child: MetricBlock(
                    icon: Icons.north_east_rounded,
                    label: 'Pending',
                    value: CurrencyFormatter.format(summary.totalPendingAmount),
                    valueColor: AppColors.amber,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoldIconSquare extends StatelessWidget {
  final IconData icon;
  const _GoldIconSquare({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: Colors.black, size: 20),
    );
  }
}

class _SurfaceIconSquare extends StatelessWidget {
  final IconData icon;
  const _SurfaceIconSquare({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(icon, color: AppColors.textPrimary, size: 20),
    );
  }
}
