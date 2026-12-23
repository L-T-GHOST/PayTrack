import 'package:flutter/material.dart';
import '../models/api_models.dart';
import '../models/customer.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/paytrack_app_bar.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  List<Customer> _customers = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final txns = await ApiService.fetchTransactions();
      if (!mounted) return;
      setState(() { _customers = buildCustomersFromTransactions(txns); _loading = false; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _customers.where((c) => _query.isEmpty || c.name.toLowerCase().contains(_query.toLowerCase())).toList();
    return Scaffold(backgroundColor: AppColors.background,
      body: SafeArea(child: RefreshIndicator(color: AppColors.gold, backgroundColor: AppColors.surfaceElevated, onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
            : _error != null ? _buildError() : _buildContent(filtered))));
  }

  Widget _buildError() => ListView(padding: const EdgeInsets.all(24), children: [
    const SizedBox(height: 60), const Icon(Icons.wifi_off_rounded, color: AppColors.textTertiary, size: 48),
    const SizedBox(height: 16), const Text('Could not load customers', style: AppTextStyles.h2, textAlign: TextAlign.center),
    const SizedBox(height: 8), Text(_error!, style: AppTextStyles.small, textAlign: TextAlign.center),
    const SizedBox(height: 24), Center(child: TextButton.icon(onPressed: _load,
        icon: const Icon(Icons.refresh, color: AppColors.gold), label: const Text('Retry', style: TextStyle(color: AppColors.gold)))),
  ]);

  Widget _buildContent(List<Customer> filtered) => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 28), children: [
    const PayTrackAppBar(), const SizedBox(height: 20),
    const Text('Customers', style: AppTextStyles.h1), const SizedBox(height: 4),
    Text('${_customers.length} customers', style: AppTextStyles.bodyMuted),
    const SizedBox(height: 16),
    Container(decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: TextField(onChanged: (v) => setState(() => _query = v), style: AppTextStyles.body, cursorColor: AppColors.gold,
        decoration: const InputDecoration(border: InputBorder.none, prefixIcon: Icon(Icons.search_rounded, color: AppColors.textTertiary, size: 20),
            hintText: 'Search customers...', hintStyle: AppTextStyles.bodyMuted, contentPadding: EdgeInsets.symmetric(vertical: 14)))),
    const SizedBox(height: 18),
    if (filtered.isEmpty)
      Padding(padding: const EdgeInsets.symmetric(vertical: 32), child: Center(child: Text(_customers.isEmpty ? 'No customers yet — record a sale to get started.' : 'No customers found', style: AppTextStyles.bodyMuted)))
    else
      for (int i = 0; i < filtered.length; i++) ...[_CustomerCard(customer: filtered[i]), if (i != filtered.length - 1) const SizedBox(height: 10)],
  ]);
}

class _CustomerCard extends StatelessWidget {
  final Customer customer;
  const _CustomerCard({required this.customer});
  @override
  Widget build(BuildContext context) => AppCard(onTap: () {},
    child: Row(children: [
      Container(width: 42, height: 42, decoration: BoxDecoration(color: AppColors.goldMuted, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center,
        child: Text(customer.initials, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 14))),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(customer.name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4), Text(customer.lastTransactionTime, style: AppTextStyles.small),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(CurrencyFormatter.format(customer.totalAmount), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4), StatusBadge(status: customer.status, fontSize: 10),
      ]),
    ]));
}
