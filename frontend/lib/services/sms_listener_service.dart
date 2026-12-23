import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';

/// Bridges the Android native [EventChannel] (fed by [SmsReceiver] and
/// [PaymentNotificationService]) to the backend's `POST /payments/raw` endpoint.
///
/// Call [SmsListenerService.start] once during app startup to begin listening.
/// The service is a no-op on non-Android platforms (web, iOS, desktop).
class SmsListenerService {
  SmsListenerService._();

  static const _channel = EventChannel('com.vyaparpulse.app/payment_events');
  static StreamSubscription<dynamic>? _subscription;

  /// Starts listening to incoming payment SMS / notifications.
  /// Safe to call multiple times — ignores if already listening.
  static void start() {
    if (_subscription != null) return;
    if (!_isAndroid) return; // Only relevant on Android

    _subscription = _channel.receiveBroadcastStream().listen(
      (dynamic event) => _handleEvent(event),
      onError: (dynamic error) {
        // Log but never crash — payment detection is a bonus, not critical path.
        debugPrint('[SmsListenerService] EventChannel error: $error');
      },
      cancelOnError: false,
    );

    debugPrint('[SmsListenerService] Started — listening for payment events.');
  }

  /// Stops the listener (e.g. on logout or app pause).
  static void stop() {
    _subscription?.cancel();
    _subscription = null;
    debugPrint('[SmsListenerService] Stopped.');
  }

  static bool get _isAndroid {
    try {
      return defaultTargetPlatform == TargetPlatform.android;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _handleEvent(dynamic event) async {
    if (event is! Map) return;

    final data = Map<String, dynamic>.from(event);
    final message = data['message'] as String?;
    final sender = data['sender'] as String?;

    if (message == null || message.trim().isEmpty) return;

    debugPrint(
      '[SmsListenerService] Received event — source=${data['source']}, '
      'sender=$sender, message=${message.length > 80 ? '${message.substring(0, 80)}…' : message}',
    );

    try {
      final result = await ApiService.submitRawPayment(
        message: message,
        sender: sender,
      );
      debugPrint('[SmsListenerService] Backend response: ${result['message']}');
    } on ApiException catch (e) {
      // Non-fatal — the app still works; we just couldn't forward this SMS.
      debugPrint('[SmsListenerService] ApiException forwarding SMS: $e');
    } catch (e) {
      debugPrint('[SmsListenerService] Unexpected error forwarding SMS: $e');
    }
  }
}
