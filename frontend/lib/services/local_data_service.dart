import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/api_models.dart';

/// Complete offline, on-device data store and business logic engine for PayTrack.
///
/// Persists transactions and payments in [SharedPreferences], starts clean with no old
/// data, calculates dashboard summaries and flexible insights (7 days, 1 month, 1 year, custom ranges),
/// and handles offline payment auto-matching and manual reviews.
class LocalDataService {
  LocalDataService._();

  static const _prefKeyTxns = 'paytrack_transactions_clean_v1';
  static const _prefKeyPayments = 'paytrack_payments_clean_v1';
  static const _prefKeyInitialized = 'paytrack_initialized_clean_v1';

  // In-memory cache for ultra-fast, synchronous-like access
  static List<ApiTransaction>? _cachedTxns;
  static List<ApiPayment>? _cachedPayments;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Ensures data is loaded from SharedPreferences or initialized clean on first run.
  static Future<void> _ensureLoaded() async {
    if (_cachedTxns != null && _cachedPayments != null) return;

    final prefs = await SharedPreferences.getInstance();
    final isInit = prefs.getBool(_prefKeyInitialized) ?? false;

    if (!isInit) {
      // First launch: Clean slate — no old transactions or old customers
      final initialTxns = <ApiTransaction>[];
      final initialPayments = <ApiPayment>[];

      await _persistTxns(prefs, initialTxns);
      await _persistPayments(prefs, initialPayments);
      await prefs.setBool(_prefKeyInitialized, true);

      _cachedTxns = initialTxns;
      _cachedPayments = initialPayments;
    } else {
      final rawTxns = prefs.getString(_prefKeyTxns);
      if (rawTxns != null) {
        try {
          final list = jsonDecode(rawTxns) as List;
          _cachedTxns = list
              .map((e) => ApiTransaction.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _cachedTxns = <ApiTransaction>[];
        }
      } else {
        _cachedTxns = <ApiTransaction>[];
      }

      final rawPayments = prefs.getString(_prefKeyPayments);
      if (rawPayments != null) {
        try {
          final list = jsonDecode(rawPayments) as List;
          _cachedPayments = list
              .map((e) => ApiPayment.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _cachedPayments = <ApiPayment>[];
        }
      } else {
        _cachedPayments = <ApiPayment>[];
      }
    }
  }

  static Future<void> _persistTxns(
      SharedPreferences prefs, List<ApiTransaction> txns) async {
    final raw = jsonEncode(txns.map((t) => t.toJson()).toList());
    await prefs.setString(_prefKeyTxns, raw);
  }

  static Future<void> _persistPayments(
      SharedPreferences prefs, List<ApiPayment> payments) async {
    final raw = jsonEncode(payments.map((p) => p.toJson()).toList());
    await prefs.setString(_prefKeyPayments, raw);
  }

  static Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    if (_cachedTxns != null) await _persistTxns(prefs, _cachedTxns!);
    if (_cachedPayments != null) await _persistPayments(prefs, _cachedPayments!);
  }

  // ---------------------------------------------------------------------------
  // Transactions API
  // ---------------------------------------------------------------------------

  /// Fetch all transactions, optionally filtered by status (PENDING / PAID).
  static Future<List<ApiTransaction>> getTransactions({String? status}) async {
    await _ensureLoaded();
    final list = _cachedTxns!;
    if (status == null || status.isEmpty) {
      return List.unmodifiable(list..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
    }
    final filtered = list.where((t) => t.status.toUpperCase() == status.toUpperCase()).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(filtered);
  }

  /// Create a new transaction locally.
  static Future<ApiTransaction> createTransaction({
    required String item,
    required double amount,
    int quantity = 1,
    String? customerName,
  }) async {
    await _ensureLoaded();

    final now = DateTime.now().toUtc();
    final txnId = 'txn_${DateTime.now().millisecondsSinceEpoch}_${_cachedTxns!.length + 1}';

    final txn = ApiTransaction(
      transactionId: txnId,
      merchantId: AppConfig.merchantId,
      customerName: customerName?.trim().isEmpty == true ? null : customerName?.trim(),
      item: item.trim(),
      quantity: quantity,
      amount: amount,
      createdAt: now,
      status: 'PENDING',
      paidAt: null,
      paymentId: null,
    );

    _cachedTxns!.insert(0, txn);

    // Try auto-matching with any un-matched CREDIT payment received within ±10 minutes of same amount
    final tenMinAgo = now.subtract(const Duration(minutes: 10));
    final tenMinAhead = now.add(const Duration(minutes: 10));

    final matchIndex = _cachedPayments!.indexWhere((p) =>
        !p.matched &&
        p.type == 'CREDIT' &&
        (p.amount - amount).abs() < 0.01 &&
        p.timestamp.isAfter(tenMinAgo) &&
        p.timestamp.isBefore(tenMinAhead));

    if (matchIndex != -1) {
      final matchedPayment = _cachedPayments![matchIndex];
      final updatedTxn = txn.copyWith(
        status: 'PAID',
        paidAt: matchedPayment.timestamp,
        paymentId: matchedPayment.paymentId,
      );
      _cachedTxns![0] = updatedTxn;
      _cachedPayments![matchIndex] = matchedPayment.copyWith(processed: true, matched: true);
      await _saveAll();
      return updatedTxn;
    }

    await _saveAll();
    return txn;
  }

  /// Dashboard summary for "today".
  static Future<ApiTodaySummary> getTodaySummary() async {
    await _ensureLoaded();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    final todays = _cachedTxns!.where((t) {
      final local = t.createdAt.toLocal();
      return !local.isBefore(todayStart) && local.isBefore(todayEnd);
    }).toList();

    final paid = todays.where((t) => t.status.toUpperCase() == 'PAID').toList();
    final pending = todays.where((t) => t.status.toUpperCase() == 'PENDING').toList();

    final paidTotal = paid.fold<double>(0.0, (s, t) => s + t.amount);
    final pendingTotal = pending.fold<double>(0.0, (s, t) => s + t.amount);

    return ApiTodaySummary(
      date: DateFormat('yyyy-MM-dd').format(now),
      merchantId: AppConfig.merchantId,
      totalTransactions: todays.length,
      paidCount: paid.length,
      pendingCount: pending.length,
      totalPaidAmount: paidTotal,
      totalPendingAmount: pendingTotal,
    );
  }

  /// Insights for 7 days, 1 month, 1 year or custom date range.
  static Future<ApiInsights> getInsights({
    int days = AppConfig.insightsDays,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _ensureLoaded();
    final now = DateTime.now();

    DateTime periodStart;
    DateTime periodEnd;
    int effectiveDays = days;

    if (startDate != null && endDate != null) {
      periodStart = DateTime(startDate.year, startDate.month, startDate.day);
      periodEnd = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
      effectiveDays = periodEnd.difference(periodStart).inDays + 1;
      if (effectiveDays < 1) effectiveDays = 1;
    } else {
      final todayStart = DateTime(now.year, now.month, now.day);
      periodStart = todayStart.subtract(Duration(days: days - 1));
      periodEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    }

    final prevStart = periodStart.subtract(Duration(days: effectiveDays));
    final prevEnd = periodStart.subtract(const Duration(seconds: 1));

    final currentTxns = _cachedTxns!.where((t) {
      final dt = t.createdAt.toLocal();
      return !dt.isBefore(periodStart) && !dt.isAfter(periodEnd);
    }).toList();

    final prevTxns = _cachedTxns!.where((t) {
      final dt = t.createdAt.toLocal();
      return !dt.isBefore(prevStart) && !dt.isAfter(prevEnd);
    }).toList();

    final paidCurrent = currentTxns.where((t) => t.status.toUpperCase() == 'PAID').toList();
    final pendingCurrent = currentTxns.where((t) => t.status.toUpperCase() == 'PENDING').toList();

    final totalRevenue = paidCurrent.fold<double>(0.0, (s, t) => s + t.amount);
    final pendingAmount = pendingCurrent.fold<double>(0.0, (s, t) => s + t.amount);
    final totalSales = totalRevenue + pendingAmount;
    final collectionRate = totalSales > 0 ? (totalRevenue / totalSales) : 0.0;

    final prevPaid = prevTxns.where((t) => t.status.toUpperCase() == 'PAID').toList();
    final prevRevenue = prevPaid.fold<double>(0.0, (s, t) => s + t.amount);

    double revenueChangePercent = 0.0;
    if (prevRevenue > 0) {
      revenueChangePercent = ((totalRevenue - prevRevenue) / prevRevenue) * 100;
    } else if (totalRevenue > 0) {
      revenueChangePercent = 100.0;
    }

    // Top product
    final Map<String, double> productTotals = {};
    for (final t in paidCurrent) {
      productTotals[t.item] = (productTotals[t.item] ?? 0.0) + t.amount;
    }
    String? topProduct;
    if (productTotals.isNotEmpty) {
      final sorted = productTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      topProduct = sorted.first.key;
    }

    // Daily / monthly breakdown
    final List<ApiDailyRevenue> dailyRevenue = [];

    if (effectiveDays >= 300) {
      // 1 Year: 12 monthly buckets
      for (int i = 11; i >= 0; i--) {
        final mDate = DateTime(now.year, now.month - i, 1);
        final mStart = DateTime(mDate.year, mDate.month, 1);
        final mEnd = DateTime(mDate.year, mDate.month + 1, 0, 23, 59, 59);
        final dateKey = DateFormat('yyyy-MM-01').format(mDate);

        final mTxns = paidCurrent.where((t) {
          final dt = t.createdAt.toLocal();
          return !dt.isBefore(mStart) && !dt.isAfter(mEnd);
        });
        final mRev = mTxns.fold<double>(0.0, (s, t) => s + t.amount);
        dailyRevenue.add(ApiDailyRevenue(
          date: dateKey,
          revenue: (mRev * 100).round() / 100,
          transactionCount: mTxns.length,
        ));
      }
    } else {
      // Daily breakdown for effectiveDays
      final Map<String, ({double revenue, int count})> dailyMap = {};
      for (int i = 0; i < effectiveDays; i++) {
        final d = periodStart.add(Duration(days: i));
        final dateKey = DateFormat('yyyy-MM-dd').format(d);
        dailyMap[dateKey] = (revenue: 0.0, count: 0);
      }

      for (final t in paidCurrent) {
        final dateKey = DateFormat('yyyy-MM-dd').format(t.createdAt.toLocal());
        if (dailyMap.containsKey(dateKey)) {
          final cur = dailyMap[dateKey]!;
          dailyMap[dateKey] = (revenue: cur.revenue + t.amount, count: cur.count + 1);
        }
      }

      for (final e in dailyMap.entries) {
        dailyRevenue.add(ApiDailyRevenue(
          date: e.key,
          revenue: (e.value.revenue * 100).round() / 100,
          transactionCount: e.value.count,
        ));
      }
    }

    return ApiInsights(
      merchantId: AppConfig.merchantId,
      periodDays: effectiveDays,
      totalRevenue: (totalRevenue * 100).round() / 100,
      revenueChangePercent: (revenueChangePercent * 10).round() / 10,
      collectionRate: (collectionRate * 10000).round() / 10000,
      pendingAmount: (pendingAmount * 100).round() / 100,
      transactionCount: currentTxns.length,
      topProduct: topProduct,
      dailyRevenue: dailyRevenue,
    );
  }

  // ---------------------------------------------------------------------------
  // Payments API
  // ---------------------------------------------------------------------------

  /// Fetch all captured payments.
  static Future<List<ApiPayment>> getPayments() async {
    await _ensureLoaded();
    final list = _cachedPayments!;
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List.unmodifiable(list);
  }

  /// Submit an already-structured payment locally.
  static Future<Map<String, dynamic>> submitPayment({
    required String type,
    required double amount,
    required DateTime timestamp,
    String? reference,
  }) async {
    await _ensureLoaded();
    final now = DateTime.now().toUtc();
    final paymentId = 'pay_${DateTime.now().millisecondsSinceEpoch}_${_cachedPayments!.length + 1}';

    final payment = ApiPayment(
      paymentId: paymentId,
      merchantId: AppConfig.merchantId,
      type: type,
      amount: amount,
      timestamp: timestamp,
      rawMessage: reference ?? 'Manual structured payment',
      processed: false,
      matched: false,
      receivedAt: now,
    );

    // Attempt match with pending transaction of same amount
    final windowStart = timestamp.subtract(const Duration(minutes: 10));
    final windowEnd = timestamp.add(const Duration(minutes: 10));

    final eligibleIdx = _cachedTxns!.indexWhere((t) =>
        t.status.toUpperCase() == 'PENDING' &&
        (t.amount - amount).abs() < 0.01 &&
        t.createdAt.isAfter(windowStart) &&
        t.createdAt.isBefore(windowEnd));

    if (eligibleIdx != -1) {
      final txn = _cachedTxns![eligibleIdx];
      final updatedTxn = txn.copyWith(
        status: 'PAID',
        paidAt: timestamp,
        paymentId: paymentId,
      );
      _cachedTxns![eligibleIdx] = updatedTxn;

      final matchedPayment = payment.copyWith(processed: true, matched: true);
      _cachedPayments!.insert(0, matchedPayment);
      await _saveAll();

      return {
        'payment': matchedPayment.toJson(),
        'matched_transaction': updatedTxn.toJson(),
        'message': 'Payment auto-matched to transaction ${updatedTxn.transactionId}.',
      };
    }

    final saved = payment.copyWith(processed: true, matched: false);
    _cachedPayments!.insert(0, saved);
    await _saveAll();

    return {
      'payment': saved.toJson(),
      'matched_transaction': null,
      'message': 'Payment logged without matching pending transaction.',
    };
  }

  /// Process raw incoming SMS locally.
  static Future<Map<String, dynamic>> submitRawPayment({
    required String message,
    String? sender,
  }) async {
    await _ensureLoaded();
    final parsed = _parsePaymentSms(message);
    final now = DateTime.now().toUtc();
    final paymentId = 'pay_${DateTime.now().millisecondsSinceEpoch}_${_cachedPayments!.length + 1}';

    if (parsed == null) {
      final payment = ApiPayment(
        paymentId: paymentId,
        merchantId: AppConfig.merchantId,
        type: 'UNKNOWN',
        amount: 0.0,
        timestamp: now,
        rawMessage: message,
        processed: true,
        matched: false,
        receivedAt: now,
      );
      _cachedPayments!.insert(0, payment);
      await _saveAll();
      return {
        'payment': payment.toJson(),
        'matched_transaction': null,
        'message': 'Could not extract payment details from message.',
      };
    }

    final payment = ApiPayment(
      paymentId: paymentId,
      merchantId: AppConfig.merchantId,
      type: parsed.type,
      amount: parsed.amount,
      timestamp: parsed.timestamp ?? now,
      rawMessage: message,
      processed: false,
      matched: false,
      receivedAt: now,
    );

    if (parsed.type != 'CREDIT') {
      final saved = payment.copyWith(processed: true, matched: false);
      _cachedPayments!.insert(0, saved);
      await _saveAll();
      return {
        'payment': saved.toJson(),
        'matched_transaction': null,
        'message': 'Debit or non-credit payment logged without reconciliation.',
      };
    }

    // Attempt auto-match against oldest PENDING transaction of exact amount within 10 min
    final windowStart = (parsed.timestamp ?? now).subtract(const Duration(minutes: 10));
    final windowEnd = (parsed.timestamp ?? now).add(const Duration(minutes: 10));

    final eligibleIdx = _cachedTxns!.indexWhere((t) =>
        t.status.toUpperCase() == 'PENDING' &&
        (t.amount - parsed.amount).abs() < 0.01 &&
        t.createdAt.isAfter(windowStart) &&
        t.createdAt.isBefore(windowEnd));

    if (eligibleIdx != -1) {
      final txn = _cachedTxns![eligibleIdx];
      final updatedTxn = txn.copyWith(
        status: 'PAID',
        paidAt: payment.timestamp,
        paymentId: payment.paymentId,
      );
      _cachedTxns![eligibleIdx] = updatedTxn;

      final matchedPayment = payment.copyWith(processed: true, matched: true);
      _cachedPayments!.insert(0, matchedPayment);

      await _saveAll();
      return {
        'payment': matchedPayment.toJson(),
        'matched_transaction': updatedTxn.toJson(),
        'message': 'Payment auto-matched to transaction ${updatedTxn.transactionId}.',
      };
    }

    // No auto-match -> logged as needsReview
    final flaggedPayment = payment.copyWith(processed: true, matched: false);
    _cachedPayments!.insert(0, flaggedPayment);
    await _saveAll();

    return {
      'payment': flaggedPayment.toJson(),
      'matched_transaction': null,
      'message': 'Payment logged. No matching pending transaction found — requires review.',
    };
  }

  /// Manually match an unmatched payment to a pending transaction.
  static Future<Map<String, dynamic>> linkPayment({
    required String paymentId,
    String? transactionId,
  }) async {
    await _ensureLoaded();

    if (transactionId == null) {
      final pIdx = _cachedPayments!.indexWhere((p) => p.paymentId == paymentId);
      if (pIdx != -1) {
        final payment = _cachedPayments![pIdx];
        final updated = payment.copyWith(processed: true, matched: false);
        _cachedPayments![pIdx] = updated;
        await _saveAll();
        return {
          'payment': updated.toJson(),
          'matched_transaction': null,
          'message': 'Payment marked as processed without match.',
        };
      }
      return {'message': 'Payment $paymentId not found.'};
    }

    final tIdx = _cachedTxns!.indexWhere((t) => t.transactionId == transactionId);
    if (tIdx == -1) {
      throw Exception('Transaction $transactionId not found.');
    }

    final pIdx = _cachedPayments!.indexWhere((p) => p.paymentId == paymentId);
    final payment = pIdx != -1 ? _cachedPayments![pIdx] : null;

    final txn = _cachedTxns![tIdx];
    final updatedTxn = txn.copyWith(
      status: 'PAID',
      paidAt: payment?.timestamp ?? DateTime.now().toUtc(),
      paymentId: paymentId,
    );
    _cachedTxns![tIdx] = updatedTxn;

    if (pIdx != -1) {
      _cachedPayments![pIdx] = payment!.copyWith(processed: true, matched: true);
    }

    await _saveAll();
    return {
      'payment': payment?.toJson(),
      'matched_transaction': updatedTxn.toJson(),
      'message': 'Payment manually matched to transaction $transactionId.',
    };
  }

  /// Stale pending transactions (> 10 minutes old).
  static Future<List<ApiTransaction>> getStalePending() async {
    await _ensureLoaded();
    final cutoff = DateTime.now().toUtc().subtract(const Duration(minutes: 10));
    final stale = _cachedTxns!.where((t) =>
        t.status.toUpperCase() == 'PENDING' &&
        t.createdAt.isBefore(cutoff)).toList();
    stale.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(stale);
  }

  /// Regex-based SMS parsing for Indian UPI & Bank SMS formats.
  static ({String type, double amount, DateTime? timestamp})? _parsePaymentSms(String text) {
    final lower = text.toLowerCase();

    // Check Credit vs Debit
    String type = 'UNKNOWN';
    if (lower.contains('credited') ||
        lower.contains('received') ||
        lower.contains('deposit') ||
        lower.contains('cr to') ||
        lower.contains('added')) {
      type = 'CREDIT';
    } else if (lower.contains('debited') ||
        lower.contains('sent') ||
        lower.contains('paid') ||
        lower.contains('dr from')) {
      type = 'DEBIT';
    }

    // Extract Amount (e.g., Rs 500, Rs. 1,200.50, INR 450)
    final amountRegex = RegExp(r'(?:rs\.?|inr)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false);
    final match = amountRegex.firstMatch(text);
    if (match == null) return null;

    final rawNum = match.group(1)!.replaceAll(',', '');
    final amount = double.tryParse(rawNum);
    if (amount == null || amount <= 0) return null;

    return (type: type, amount: amount, timestamp: DateTime.now().toUtc());
  }

  /// Reset all data back to clean state.
  static Future<void> resetData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyTxns);
    await prefs.remove(_prefKeyPayments);
    await prefs.remove(_prefKeyInitialized);
    _cachedTxns = <ApiTransaction>[];
    _cachedPayments = <ApiPayment>[];
    await _persistTxns(prefs, _cachedTxns!);
    await _persistPayments(prefs, _cachedPayments!);
    await prefs.setBool(_prefKeyInitialized, true);
  }
}
