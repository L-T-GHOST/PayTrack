import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// A single item in the merchant's product catalog.
class CatalogItem {
  final String id;   // stable UUID-like key
  final String name;
  final double price;

  const CatalogItem({required this.id, required this.name, required this.price});

  CatalogItem copyWith({String? name, double? price}) => CatalogItem(
        id: id,
        name: name ?? this.name,
        price: price ?? this.price,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'price': price};

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
        id: j['id'] as String,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
      );
}

/// Persists the merchant's product catalog in SharedPreferences.
/// Falls back to a sensible default list on first launch.
class CatalogService {
  CatalogService._();

  static const _key = 'paytrack_catalog_v1';

  static final List<CatalogItem> _defaults = [
    const CatalogItem(id: 'd1', name: 'Rice bag (5kg)', price: 500),
    const CatalogItem(id: 'd2', name: 'Cooking oil (1L)', price: 180),
    const CatalogItem(id: 'd3', name: 'Notebook', price: 120),
    const CatalogItem(id: 'd4', name: 'Tea packet', price: 70),
    const CatalogItem(id: 'd5', name: 'Detergent', price: 240),
    const CatalogItem(id: 'd6', name: 'Sugar (1kg)', price: 48),
  ];

  // ── Public API ────────────────────────────────────────────────────────────

  /// Load the saved catalog. Returns defaults if nothing saved yet.
  static Future<List<CatalogItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return List.from(_defaults);
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => CatalogItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return List.from(_defaults);
    }
  }

  /// Persist the full catalog list.
  static Future<void> save(List<CatalogItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((i) => i.toJson()).toList()));
  }

  /// Add a new item and persist.
  static Future<List<CatalogItem>> add(List<CatalogItem> current, String name, double price) async {
    final id = 'u${DateTime.now().millisecondsSinceEpoch}';
    final updated = [...current, CatalogItem(id: id, name: name, price: price)];
    await save(updated);
    return updated;
  }

  /// Update an existing item by id and persist.
  static Future<List<CatalogItem>> update(
      List<CatalogItem> current, String id, String name, double price) async {
    final updated = current
        .map((i) => i.id == id ? i.copyWith(name: name, price: price) : i)
        .toList();
    await save(updated);
    return updated;
  }

  /// Delete an item by id and persist.
  static Future<List<CatalogItem>> delete(List<CatalogItem> current, String id) async {
    final updated = current.where((i) => i.id != id).toList();
    await save(updated);
    return updated;
  }
}
