import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/custom_button.dart';
import '../widgets/paytrack_app_bar.dart';
import 'manage_catalog_screen.dart';

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------
class RecordSaleScreen extends StatefulWidget {
  final void Function(int index)? onNavigate;
  const RecordSaleScreen({super.key, this.onNavigate});

  @override
  State<RecordSaleScreen> createState() => _RecordSaleScreenState();
}

class _RecordSaleScreenState extends State<RecordSaleScreen> {
  List<CatalogItem> _catalog = [];
  List<int> _quantities = [];   // index-matched to _catalog
  bool _catalogLoading = true;

  bool _showReview = false;
  bool _submitting = false;

  // Review card controllers
  final _customerCtrl = TextEditingController();
  final _customItemCtrl = TextEditingController();
  final _customQtyCtrl = TextEditingController(text: '1');
  final _customPriceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _customItemCtrl.dispose();
    _customQtyCtrl.dispose();
    _customPriceCtrl.dispose();
    super.dispose();
  }

  // ── Catalog loading ────────────────────────────────────────────────────────
  Future<void> _loadCatalog() async {
    setState(() => _catalogLoading = true);
    final items = await CatalogService.load();
    if (!mounted) return;
    setState(() {
      _catalog = items;
      _quantities = List.filled(items.length, 0);
      _catalogLoading = false;
    });
  }

  Future<void> _openManageCatalog() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ManageCatalogScreen(initial: _catalog),
      ),
    );
    if (changed == true && mounted) {
      // Preserve quantities for items that still exist
      final Map<String, int> prevQtys = {
        for (int i = 0; i < _catalog.length; i++) _catalog[i].id: _quantities[i],
      };
      final items = await CatalogService.load();
      if (!mounted) return;
      setState(() {
        _catalog = items;
        _quantities = items.map((item) => prevQtys[item.id] ?? 0).toList();
      });
    }
  }

  // ── Derived values ─────────────────────────────────────────────────────────
  double get _total {
    double sum = 0;
    for (int i = 0; i < _catalog.length; i++) {
      sum += _quantities[i] * _catalog[i].price;
    }
    final customQty = int.tryParse(_customQtyCtrl.text.trim()) ?? 0;
    final customPrice = double.tryParse(_customPriceCtrl.text.trim()) ?? 0;
    if (_customItemCtrl.text.trim().isNotEmpty && customPrice > 0) {
      sum += customQty * customPrice;
    }
    return sum;
  }

  bool get _hasItems => _quantities.any((q) => q > 0);

  // ── Actions ────────────────────────────────────────────────────────────────
  void _increment(int index) => setState(() => _quantities[index]++);
  void _decrement(int index) {
    if (_quantities[index] > 0) setState(() => _quantities[index]--);
  }

  void _openReview() {
    if (!_hasItems) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one item')),
      );
      return;
    }
    setState(() => _showReview = true);
  }

  void _cancelReview() => setState(() => _showReview = false);

  Future<void> _confirmSave() async {
    // Build label: "Rice bag (5kg) x2, Notebook x1"
    final parts = <String>[];
    for (int i = 0; i < _catalog.length; i++) {
      if (_quantities[i] > 0) {
        parts.add('${_catalog[i].name} x${_quantities[i]}');
      }
    }
    final customItem = _customItemCtrl.text.trim();
    final customQty = int.tryParse(_customQtyCtrl.text.trim()) ?? 1;
    final customPrice = double.tryParse(_customPriceCtrl.text.trim()) ?? 0;
    if (customItem.isNotEmpty && customPrice > 0) {
      parts.add('$customItem x$customQty');
    }

    final itemLabel = parts.join(', ');
    final totalAmount = _total;

    if (itemLabel.isEmpty || totalAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No items selected')),
      );
      return;
    }

    final totalQty = _quantities.fold(0, (s, q) => s + q) +
        (customItem.isNotEmpty && customPrice > 0 ? customQty : 0);

    setState(() => _submitting = true);
    try {
      // One combined transaction for the whole sale
      await ApiService.createTransaction(
        item: itemLabel,
        quantity: totalQty,
        amount: totalAmount,
        customerName: _customerCtrl.text.trim().isEmpty
            ? null
            : _customerCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Sale of ${CurrencyFormatter.format(totalAmount)} recorded!')),
      );
      _resetAll();
      widget.onNavigate?.call(1); // jump to Ledger
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.message}')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _resetAll() {
    setState(() {
      _quantities = List.filled(_catalog.length, 0);
      _showReview = false;
      _submitting = false;
    });
    _customerCtrl.clear();
    _customItemCtrl.clear();
    _customQtyCtrl.text = '1';
    _customPriceCtrl.clear();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: _catalogLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
            : _showReview
                ? _buildReview()
                : _buildPicker(),
      ),
    );
  }

  // ── Item Picker ──────────────────────────────────────────────────────────

  Widget _buildPicker() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: PayTrackAppBar(),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Record a sale', style: AppTextStyles.h1),
                  SizedBox(height: 4),
                  Text('Select items sold to the customer',
                      style: AppTextStyles.bodyMuted),
                ],
              ),
              // "Manage items" icon button
              GestureDetector(
                onTap: _openManageCatalog,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_outlined,
                          size: 14, color: AppColors.gold),
                      SizedBox(width: 5),
                      Text('Edit catalog',
                          style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Catalog list ───────────────────────────────────────────
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _catalog.isEmpty
                ? AppCard(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.inventory_2_outlined,
                                color: AppColors.textTertiary, size: 40),
                            const SizedBox(height: 12),
                            const Text('No items in catalog',
                                style: AppTextStyles.bodyMuted),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: _openManageCatalog,
                              child: const Text('Tap "Edit catalog" to add items',
                                  style: TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : AppCard(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('YOUR REGULAR ITEMS',
                            style: AppTextStyles.caption),
                        const SizedBox(height: 12),
                        Expanded(
                          child: ListView.separated(
                            physics: const ClampingScrollPhysics(),
                            itemCount: _catalog.length,
                            separatorBuilder: (_, __) => const Divider(
                                height: 1, color: AppColors.divider),
                            itemBuilder: (context, i) {
                              final item = _catalog[i];
                              final qty = _quantities[i];
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(item.name,
                                              style: AppTextStyles.body.copyWith(
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 2),
                                          Text(
                                            '₹${item.price.toStringAsFixed(item.price % 1 == 0 ? 0 : 2)}',
                                            style: AppTextStyles.small.copyWith(
                                                color: AppColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // − button
                                    _CounterBtn(
                                      icon: Icons.remove,
                                      active: qty > 0,
                                      onTap: () => _decrement(i),
                                    ),
                                    SizedBox(
                                      width: 32,
                                      child: Text(
                                        '$qty',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.body.copyWith(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    // + button
                                    _CounterBtn(
                                      icon: Icons.add,
                                      active: true,
                                      filled: true,
                                      onTap: () => _increment(i),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 12),

        // ── Total bar ──────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total', style: AppTextStyles.h2),
              Text(
                '₹${_total.toStringAsFixed(0)}',
                style: AppTextStyles.h1.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Review sale button ─────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: PrimaryButton(
            label: 'Review sale',
            enabled: _hasItems,
            onPressed: _hasItems ? _openReview : null,
          ),
        ),
      ],
    );
  }

  // ── Review / Confirm Card ────────────────────────────────────────────────

  Widget _buildReview() {
    final selectedItems = <Map<String, dynamic>>[];
    for (int i = 0; i < _catalog.length; i++) {
      if (_quantities[i] > 0) {
        selectedItems.add({
          'name': _catalog[i].name,
          'qty': _quantities[i],
          'subtotal': _quantities[i] * _catalog[i].price,
        });
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back arrow + title
          Row(
            children: [
              GestureDetector(
                onTap: _cancelReview,
                child: const Icon(Icons.arrow_back_rounded,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(width: 14),
              const Text('Review Sale', style: AppTextStyles.h1),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CONFIRM SALE', style: AppTextStyles.caption),
                    const SizedBox(height: 14),

                    // Customer name
                    _labeledField('Customer (optional)', _customerCtrl,
                        hint: 'e.g. Customer name'),
                    const SizedBox(height: 16),

                    // Selected items summary
                    const Text('ITEMS', style: AppTextStyles.caption),
                    const SizedBox(height: 8),
                    for (final item in selectedItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${item["name"]} × ${item["qty"]}',
                                style: AppTextStyles.body),
                            Text(
                              '₹${(item["subtotal"] as double).toStringAsFixed(0)}',
                              style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),

                    const Divider(color: AppColors.divider, height: 20),

                    // Optional custom item
                    const Text('ADD CUSTOM ITEM (OPTIONAL)',
                        style: AppTextStyles.caption),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: _labeledField('Item name', _customItemCtrl,
                              hint: 'e.g. Biscuit'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: _labeledField('Qty', _customQtyCtrl,
                              hint: '1', numeric: true),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: _labeledField('Price (₹)', _customPriceCtrl,
                              hint: '0', numeric: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Total
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: AppTextStyles.h2),
                          Text(
                            CurrencyFormatter.format(_total),
                            style: AppTextStyles.h2.copyWith(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Confirm / cancel
                    Row(
                      children: [
                        Expanded(
                          child: _submitting
                              ? const Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.gold))
                              : PrimaryButton(
                                  label: 'Confirm & save',
                                  icon: Icons.check_rounded,
                                  onPressed: _confirmSave,
                                ),
                        ),
                        const SizedBox(width: 12),
                        IconSquareButton(
                          icon: Icons.close_rounded,
                          onPressed: _cancelReview,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _labeledField(
    String label,
    TextEditingController ctrl, {
    String? hint,
    bool numeric = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.small),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: ctrl,
            keyboardType:
                numeric ? TextInputType.number : TextInputType.text,
            style: AppTextStyles.body,
            cursorColor: AppColors.gold,
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              hintText: hint,
              hintStyle: AppTextStyles.bodyMuted,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Counter button
// ---------------------------------------------------------------------------
class _CounterBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final bool filled;
  final VoidCallback onTap;

  const _CounterBtn({
    required this.icon,
    required this.active,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: active ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: filled
              ? AppColors.gold
              : active
                  ? AppColors.surfaceElevated
                  : AppColors.surfaceElevated.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: filled
                ? AppColors.gold
                : active
                    ? AppColors.border
                    : AppColors.border.withValues(alpha: 0.4),
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: filled
              ? Colors.black
              : active
                  ? AppColors.textPrimary
                  : AppColors.textTertiary,
        ),
      ),
    );
  }
}
