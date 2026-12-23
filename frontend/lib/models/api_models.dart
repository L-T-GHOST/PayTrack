import 'package:intl/intl.dart';
import 'transaction.dart';
import 'customer.dart';

// ---------------------------------------------------------------------------
// Transaction
// ---------------------------------------------------------------------------

class ApiTransaction {
  final String transactionId;
  final String merchantId;
  final String? customerName;
  final String item;
  final int quantity;
  final double amount;
  final DateTime createdAt;
  final String status; // PENDING | PAID
  final DateTime? paidAt;
  final String? paymentId;

  const ApiTransaction({
    required this.transactionId,
    required this.merchantId,
    this.customerName,
    required this.item,
    required this.quantity,
    required this.amount,
    required this.createdAt,
    required this.status,
    this.paidAt,
    this.paymentId,
  });

  factory ApiTransaction.fromJson(Map<String, dynamic> json) {
    return ApiTransaction(
      transactionId: json['transaction_id'] as String,
      merchantId: json['merchant_id'] as String,
      customerName: json['customer_name'] as String?,
      item: json['item'] as String,
      quantity: (json['quantity'] as num).toInt(),
      amount: (json['amount'] as num).toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
      status: json['status'] as String,
      paidAt: json['paid_at'] != null ? DateTime.parse(json['paid_at'] as String) : null,
      paymentId: json['payment_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'transaction_id': transactionId,
        'merchant_id': merchantId,
        'customer_name': customerName,
        'item': item,
        'quantity': quantity,
        'amount': amount,
        'created_at': createdAt.toIso8601String(),
        'status': status,
        'paid_at': paidAt?.toIso8601String(),
        'payment_id': paymentId,
      };

  ApiTransaction copyWith({
    String? status,
    DateTime? paidAt,
    String? paymentId,
    String? customerName,
    String? item,
    int? quantity,
    double? amount,
  }) =>
      ApiTransaction(
        transactionId: transactionId,
        merchantId: merchantId,
        customerName: customerName ?? this.customerName,
        item: item ?? this.item,
        quantity: quantity ?? this.quantity,
        amount: amount ?? this.amount,
        createdAt: createdAt,
        status: status ?? this.status,
        paidAt: paidAt ?? this.paidAt,
        paymentId: paymentId ?? this.paymentId,
      );

  /// Convert to the UI-level AppTransaction used across all widgets.
  AppTransaction toAppTransaction() {
    final timeStr = DateFormat('h:mm a').format(createdAt.toLocal());
    final displayName = customerName?.isNotEmpty == true ? customerName! : item;

    PaymentStatus uiStatus;
    switch (status.toUpperCase()) {
      case 'PAID':
        uiStatus = PaymentStatus.paid;
        break;
      case 'PENDING':
      default:
        uiStatus = PaymentStatus.pending;
        break;
    }

    return AppTransaction(
      id: transactionId,
      name: displayName,
      amount: amount,
      time: timeStr,
      status: uiStatus,
      item: item,
      quantity: quantity,
      createdAt: createdAt.toLocal(),
    );
  }
}

// ---------------------------------------------------------------------------
// Payment
// ---------------------------------------------------------------------------

class ApiPayment {
  final String paymentId;
  final String merchantId;
  final String type; // CREDIT | DEBIT | UNKNOWN
  final double amount;
  final DateTime timestamp;
  final String? rawMessage;
  final bool processed;
  final bool matched;
  final DateTime receivedAt;

  const ApiPayment({
    required this.paymentId,
    required this.merchantId,
    required this.type,
    required this.amount,
    required this.timestamp,
    this.rawMessage,
    required this.processed,
    required this.matched,
    required this.receivedAt,
  });

  factory ApiPayment.fromJson(Map<String, dynamic> json) {
    return ApiPayment(
      paymentId: json['payment_id'] as String,
      merchantId: json['merchant_id'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
      rawMessage: json['raw_message'] as String?,
      processed: json['processed'] as bool,
      matched: json['matched'] as bool,
      receivedAt: DateTime.parse(json['received_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'payment_id': paymentId,
        'merchant_id': merchantId,
        'type': type,
        'amount': amount,
        'timestamp': timestamp.toIso8601String(),
        'raw_message': rawMessage,
        'processed': processed,
        'matched': matched,
        'received_at': receivedAt.toIso8601String(),
      };

  ApiPayment copyWith({
    bool? processed,
    bool? matched,
  }) =>
      ApiPayment(
        paymentId: paymentId,
        merchantId: merchantId,
        type: type,
        amount: amount,
        timestamp: timestamp,
        rawMessage: rawMessage,
        processed: processed ?? this.processed,
        matched: matched ?? this.matched,
        receivedAt: receivedAt,
      );

  /// True if this payment arrived but could not be auto-matched to a transaction.
  bool get needsReview => processed && !matched && type == 'CREDIT';
}

// ---------------------------------------------------------------------------
// Today's Summary
// ---------------------------------------------------------------------------

class ApiTodaySummary {
  final String date;
  final String merchantId;
  final int totalTransactions;
  final int paidCount;
  final int pendingCount;
  final double totalPaidAmount;
  final double totalPendingAmount;

  const ApiTodaySummary({
    required this.date,
    required this.merchantId,
    required this.totalTransactions,
    required this.paidCount,
    required this.pendingCount,
    required this.totalPaidAmount,
    required this.totalPendingAmount,
  });

  factory ApiTodaySummary.fromJson(Map<String, dynamic> json) {
    return ApiTodaySummary(
      date: json['date'] as String,
      merchantId: json['merchant_id'] as String,
      totalTransactions: (json['total_transactions'] as num).toInt(),
      paidCount: (json['paid_count'] as num).toInt(),
      pendingCount: (json['pending_count'] as num).toInt(),
      totalPaidAmount: (json['total_paid_amount'] as num).toDouble(),
      totalPendingAmount: (json['total_pending_amount'] as num).toDouble(),
    );
  }

  double get collectedPercent {
    final total = totalPaidAmount + totalPendingAmount;
    return total > 0 ? totalPaidAmount / total : 0.0;
  }
}

// ---------------------------------------------------------------------------
// Insights / 7-day summary
// ---------------------------------------------------------------------------

class ApiDailyRevenue {
  final String date;
  final double revenue;
  final int transactionCount;

  const ApiDailyRevenue({
    required this.date,
    required this.revenue,
    required this.transactionCount,
  });

  factory ApiDailyRevenue.fromJson(Map<String, dynamic> json) {
    return ApiDailyRevenue(
      date: json['date'] as String,
      revenue: (json['revenue'] as num).toDouble(),
      transactionCount: (json['transaction_count'] as num).toInt(),
    );
  }
}

class ApiInsights {
  final String merchantId;
  final int periodDays;
  final double totalRevenue;
  final double revenueChangePercent;
  final double collectionRate;
  final double pendingAmount;
  final int transactionCount;
  final String? topProduct;
  final List<ApiDailyRevenue> dailyRevenue;

  const ApiInsights({
    required this.merchantId,
    required this.periodDays,
    required this.totalRevenue,
    required this.revenueChangePercent,
    required this.collectionRate,
    required this.pendingAmount,
    required this.transactionCount,
    this.topProduct,
    required this.dailyRevenue,
  });

  factory ApiInsights.fromJson(Map<String, dynamic> json) {
    return ApiInsights(
      merchantId: json['merchant_id'] as String,
      periodDays: (json['period_days'] as num).toInt(),
      totalRevenue: (json['total_revenue'] as num).toDouble(),
      revenueChangePercent: (json['revenue_change_percent'] as num).toDouble(),
      collectionRate: (json['collection_rate'] as num).toDouble(),
      pendingAmount: (json['pending_amount'] as num).toDouble(),
      transactionCount: (json['transaction_count'] as num).toInt(),
      topProduct: json['top_product'] as String?,
      dailyRevenue: (json['daily_revenue'] as List)
          .map((e) => ApiDailyRevenue.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Revenue values as a simple list for the chart widget (0-100 normalised).
  List<double> get revenueTrendNormalized {
    if (dailyRevenue.isEmpty) return [];
    final max = dailyRevenue.map((d) => d.revenue).reduce((a, b) => a > b ? a : b);
    if (max == 0) return dailyRevenue.map((_) => 0.0).toList();
    return dailyRevenue.map((d) => (d.revenue / max) * 100).toList();
  }

  /// Raw revenue values for chart display.
  List<double> get revenueTrendRaw =>
      dailyRevenue.map((d) => d.revenue).toList();

  /// Day / period labels for chart.
  List<String> get dayLabels {
    if (periodDays >= 300) {
      return dailyRevenue.map((d) {
        try {
          final dt = DateTime.parse(d.date);
          return DateFormat('MMM').format(dt);
        } catch (_) {
          return d.date;
        }
      }).toList();
    }
    if (periodDays > 14) {
      return dailyRevenue.map((d) {
        try {
          final dt = DateTime.parse(d.date);
          return DateFormat('d MMM').format(dt);
        } catch (_) {
          return d.date;
        }
      }).toList();
    }
    return dailyRevenue.map((d) {
      try {
        final dt = DateTime.parse(d.date);
        return DateFormat('EEE').format(dt);
      } catch (_) {
        return d.date;
      }
    }).toList();
  }
}

// ---------------------------------------------------------------------------
// Helpers for Customers screen — derived from transactions
// ---------------------------------------------------------------------------

/// Groups a list of ApiTransaction into Customer objects by customer_name.
List<Customer> buildCustomersFromTransactions(List<ApiTransaction> txns) {
  final Map<String, List<ApiTransaction>> grouped = {};
  for (final t in txns) {
    final key = t.customerName?.isNotEmpty == true ? t.customerName! : t.item;
    grouped.putIfAbsent(key, () => []).add(t);
  }

  return grouped.entries.map((e) {
    final name = e.key;
    final list = e.value;
    // Sort by most recent
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final latest = list.first;
    final total = list.fold<double>(0, (s, t) => s + t.amount);
    final hasPending = list.any((t) => t.status == 'PENDING');
    final allPaid = list.every((t) => t.status == 'PAID');

    final initials = name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();

    PaymentStatus status;
    if (allPaid) {
      status = PaymentStatus.paid;
    } else if (hasPending) {
      status = PaymentStatus.pending;
    } else {
      status = PaymentStatus.partial;
    }

    final timeStr = DateFormat("d MMM · h:mm a").format(latest.createdAt.toLocal());

    return Customer(
      id: name,
      name: name,
      initials: initials.isEmpty ? '?' : initials,
      totalAmount: total,
      lastTransactionTime: timeStr,
      status: status,
    );
  }).toList()
    ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
}

