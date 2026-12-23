import 'package:flutter/material.dart';
import '../services/catalog_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_card.dart';
import '../widgets/custom_button.dart';
import '../widgets/paytrack_app_bar.dart';

/// Screen that lets the merchant add, edit and delete items in their catalog.
/// Opened from the Record Sale screen via the "Manage items" button.
/// Returns `true` if the catalog was modified (so the caller can reload).
class ManageCatalogScreen extends StatefulWidget {
  final List<CatalogItem> initial;
  const ManageCatalogScreen({super.key, required this.initial});

  @override
  State<ManageCatalogScreen> createState() => _ManageCatalogScreenState();
}

class _ManageCatalogScreenState extends State<ManageCatalogScreen> {
  late List<CatalogItem> _items;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.initial);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _markChanged(List<CatalogItem> updated) {
    setState(() {
      _items = updated;
      _changed = true;
    });
  }

  Future<void> _deleteItem(CatalogItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete item?', style: AppTextStyles.h2),
        content: Text(
          'Remove "${item.name}" from your catalog?',
          style: AppTextStyles.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final updated = await CatalogService.delete(_items, item.id);
      _markChanged(updated);
    }
  }

  void _showItemSheet({CatalogItem? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItemSheet(
        existing: existing,
        onSave: (name, price) async {
          List<CatalogItem> updated;
          if (existing == null) {
            updated = await CatalogService.add(_items, name, price);
          } else {
            updated = await CatalogService.update(_items, existing.id, name, price);
          }
          if (mounted) _markChanged(updated);
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (_, __) {},
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: PayTrackAppBar(),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(_changed),
                      child: const Icon(Icons.arrow_back_rounded,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Manage Items', style: AppTextStyles.h1),
                          Text('Tap + to add · tap item to edit · swipe to delete',
                              style: AppTextStyles.bodyMuted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── List ────────────────────────────────────────────
              Expanded(
                child: _items.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                color: AppColors.textTertiary, size: 48),
                            SizedBox(height: 12),
                            Text('No items yet',
                                style: AppTextStyles.bodyMuted),
                            SizedBox(height: 6),
                            Text('Tap + below to add your first product',
                                style: AppTextStyles.small),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final item = _items[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Dismissible(
                              key: Key(item.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: AppColors.red.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.delete_outline,
                                    color: AppColors.red),
                              ),
                              confirmDismiss: (_) async {
                                await _deleteItem(item);
                                return false; // We handle deletion ourselves
                              },
                              child: AppCard(
                                onTap: () => _showItemSheet(existing: item),
                                child: Row(
                                  children: [
                                    // Drag handle aesthetic
                                    const Icon(Icons.drag_handle_rounded,
                                        color: AppColors.textTertiary, size: 18),
                                    const SizedBox(width: 12),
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
                                                color: AppColors.gold),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.edit_outlined,
                                        color: AppColors.textTertiary, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // ── Add button ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: PrimaryButton(
                  label: 'Add new item',
                  icon: Icons.add_rounded,
                  onPressed: () => _showItemSheet(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom sheet for Add / Edit
// ---------------------------------------------------------------------------

class _ItemSheet extends StatefulWidget {
  final CatalogItem? existing;
  final Future<void> Function(String name, double price) onSave;

  const _ItemSheet({this.existing, required this.onSave});

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  bool _saving = false;
  String? _nameError;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    _nameCtrl =
        TextEditingController(text: widget.existing?.name ?? '');
    _priceCtrl = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.price
              .toStringAsFixed(widget.existing!.price % 1 == 0 ? 0 : 2)
          : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    bool ok = true;
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _nameError = 'Name is required');
      ok = false;
    } else {
      setState(() => _nameError = null);
    }
    final price = double.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) {
      setState(() => _priceError = 'Enter a valid price > 0');
      ok = false;
    } else {
      setState(() => _priceError = null);
    }
    return ok;
  }

  Future<void> _save() async {
    if (!_validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(
        _nameCtrl.text.trim(),
        double.parse(_priceCtrl.text.trim()),
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(isEdit ? 'Edit item' : 'Add new item',
                style: AppTextStyles.h2),
            const SizedBox(height: 18),
            // Name
            _SheetField(
              label: 'Item name',
              controller: _nameCtrl,
              hint: 'e.g. Butter milk (500ml)',
              errorText: _nameError,
            ),
            const SizedBox(height: 12),
            // Price
            _SheetField(
              label: 'Price (₹)',
              controller: _priceCtrl,
              hint: '0',
              errorText: _priceError,
              numeric: true,
            ),
            const SizedBox(height: 24),
            _saving
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.gold))
                : PrimaryButton(
                    label: isEdit ? 'Save changes' : 'Add to catalog',
                    icon: isEdit ? Icons.check_rounded : Icons.add_rounded,
                    onPressed: _save,
                  ),
          ],
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final String? errorText;
  final bool numeric;

  const _SheetField({
    required this.label,
    required this.controller,
    required this.hint,
    this.errorText,
    this.numeric = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.small),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? AppColors.red : AppColors.border,
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType:
                numeric ? TextInputType.number : TextInputType.text,
            style: AppTextStyles.body,
            cursorColor: AppColors.gold,
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              hintText: hint,
              hintStyle: AppTextStyles.bodyMuted,
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(errorText!,
              style: AppTextStyles.small.copyWith(color: AppColors.red)),
        ],
      ],
    );
  }
}
