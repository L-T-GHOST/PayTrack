import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../config/app_config.dart';
import '../models/api_models.dart';
import 'local_data_service.dart';

/// Thrown when any API call fails (network error, non-2xx status, etc.).
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiService {
  ApiService._();

  static const _base = AppConfig.baseUrl;
  static const _mid = AppConfig.merchantId;
  static final _client = http.Client();

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  static Uri _uri(String path, [Map<String, String>? query]) {
    final q = {'merchant_id': _mid, ...?query};
    return Uri.parse('$_base$path').replace(queryParameters: q);
  }

  static dynamic _decode(http.Response res, String label) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(utf8.decode(res.bodyBytes));
    }
    throw ApiException(
      '$label failed: ${res.statusCode} ${res.reasonPhrase}',
      statusCode: res.statusCode,
    );
  }

  static Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on ApiException {
      rethrow;
    } on SocketException catch (e) {
      throw ApiException('Cannot reach backend: ${e.message}');
    } on http.ClientException catch (e) {
      throw ApiException('HTTP error: ${e.message}');
    } catch (e) {
      throw ApiException('Unexpected error: $e');
    }
  }

  // -------------------------------------------------------------------------
  // Transactions
  // -------------------------------------------------------------------------

  /// Fetch all transactions, optionally filtered by status (PENDING / PAID).
  static Future<List<ApiTransaction>> fetchTransactions({String? status}) async {
    if (AppConfig.offlineMode) {
      return LocalDataService.getTransactions(status: status);
    }
    return _guard(() async {
      final q = status != null ? {'status': status} : null;
      final res = await _client.get(_uri('/transactions', q), headers: _headers);
      final List data = _decode(res, 'fetchTransactions');
      return data.map((e) => ApiTransaction.fromJson(e as Map<String, dynamic>)).toList();
    });
  }

  /// Today's summary (total / paid / pending counts and amounts).
  static Future<ApiTodaySummary> fetchTodaySummary() async {
    if (AppConfig.offlineMode) {
      return LocalDataService.getTodaySummary();
    }
    return _guard(() async {
      final res = await _client.get(_uri('/transactions/today'), headers: _headers);
      return ApiTodaySummary.fromJson(_decode(res, 'fetchTodaySummary'));
    });
  }

  /// Flexible insights for the Insights screen (7 days, 1 month, 1 year or custom range).
  static Future<ApiInsights> fetchInsights({
    int days = AppConfig.insightsDays,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (AppConfig.offlineMode) {
      return LocalDataService.getInsights(days: days, startDate: startDate, endDate: endDate);
    }
    return _guard(() async {
      final queryParams = {'days': '$days'};
      if (startDate != null) queryParams['start_date'] = DateFormat('yyyy-MM-dd').format(startDate);
      if (endDate != null) queryParams['end_date'] = DateFormat('yyyy-MM-dd').format(endDate);
      final res = await _client.get(
        _uri('/transactions/insights', queryParams),
        headers: _headers,
      );
      return ApiInsights.fromJson(_decode(res, 'fetchInsights'));
    });
  }

  /// Stale pending transactions (for alert badge).
  static Future<List<ApiTransaction>> fetchStalePending() async {
    if (AppConfig.offlineMode) {
      return LocalDataService.getStalePending();
    }
    return _guard(() async {
      final res = await _client.get(_uri('/transactions/pending/stale'), headers: _headers);
      final List data = _decode(res, 'fetchStalePending');
      return data.map((e) => ApiTransaction.fromJson(e as Map<String, dynamic>)).toList();
    });
  }

  /// Create a new pending transaction (called from Record Sale screen).
  static Future<ApiTransaction> createTransaction({
    required String item,
    required int quantity,
    required double amount,
    String? customerName,
  }) async {
    if (AppConfig.offlineMode) {
      return LocalDataService.createTransaction(
        item: item,
        quantity: quantity,
        amount: amount,
        customerName: customerName,
      );
    }
    return _guard(() async {
      final body = jsonEncode({
        'item': item,
        'quantity': quantity,
        'amount': amount,
        'merchant_id': _mid,
        if (customerName != null && customerName.isNotEmpty)
          'customer_name': customerName,
      });
      final res = await _client.post(
        Uri.parse('$_base/transactions'),
        headers: _headers,
        body: body,
      );
      return ApiTransaction.fromJson(_decode(res, 'createTransaction'));
    });
  }

  // -------------------------------------------------------------------------
  // Payments
  // -------------------------------------------------------------------------

  /// Fetch all processed payments for the merchant.
  static Future<List<ApiPayment>> fetchPayments() async {
    if (AppConfig.offlineMode) {
      return LocalDataService.getPayments();
    }
    return _guard(() async {
      final res = await _client.get(_uri('/payments'), headers: _headers);
      final List data = _decode(res, 'fetchPayments');
      return data.map((e) => ApiPayment.fromJson(e as Map<String, dynamic>)).toList();
    });
  }

  /// Submit an already-structured payment (used by Payment Review screen
  /// when the user manually confirms a match).
  static Future<Map<String, dynamic>> submitPayment({
    required String type,
    required double amount,
    required DateTime timestamp,
    String? reference,
  }) async {
    if (AppConfig.offlineMode) {
      return LocalDataService.submitPayment(
        type: type,
        amount: amount,
        timestamp: timestamp,
        reference: reference,
      );
    }
    return _guard(() async {
      final body = jsonEncode({
        'type': type,
        'amount': amount,
        'timestamp': timestamp.toIso8601String(),
        'merchant_id': _mid,
        if (reference != null) 'reference': reference,
      });
      final res = await _client.post(
        Uri.parse('$_base/payments'),
        headers: _headers,
        body: body,
      );
      return _decode(res, 'submitPayment') as Map<String, dynamic>;
    });
  }

  /// Submit raw bank/UPI SMS text to be parsed and matched by the backend.
  static Future<Map<String, dynamic>> submitRawPayment({
    required String message,
    String? sender,
  }) async {
    if (AppConfig.offlineMode) {
      return LocalDataService.submitRawPayment(
        message: message,
        sender: sender,
      );
    }
    return _guard(() async {
      final body = jsonEncode({
        'message': message,
        'merchant_id': _mid,
        if (sender != null) 'sender': sender,
      });
      final res = await _client.post(
        Uri.parse('$_base/payments/raw'),
        headers: _headers,
        body: body,
      );
      return _decode(res, 'submitRawPayment') as Map<String, dynamic>;
    });
  }

  /// Manually link an existing unmatched payment to a pending transaction.
  static Future<Map<String, dynamic>> linkPayment({
    required String paymentId,
    String? transactionId,
  }) async {
    if (AppConfig.offlineMode) {
      return LocalDataService.linkPayment(
        paymentId: paymentId,
        transactionId: transactionId,
      );
    }
    return _guard(() async {
      final body = jsonEncode({
        'transaction_id': transactionId,
      });
      final res = await _client.patch(
        Uri.parse('$_base/payments/$paymentId/match'),
        headers: _headers,
        body: body,
      );
      return _decode(res, 'linkPayment') as Map<String, dynamic>;
    });
  }

  // -------------------------------------------------------------------------
  // Health
  // -------------------------------------------------------------------------

  /// Quick reachability check. Returns true if the service is up.
  static Future<bool> healthCheck() async {
    if (AppConfig.offlineMode) {
      return true;
    }
    try {
      final res = await _client
          .get(Uri.parse('$_base/health'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

