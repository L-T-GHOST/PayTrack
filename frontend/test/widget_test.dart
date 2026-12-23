import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paytrack/models/api_models.dart';
import 'package:paytrack/models/transaction.dart';
import 'package:paytrack/utils/currency_formatter.dart';
import 'package:paytrack/widgets/app_card.dart';
import 'package:paytrack/widgets/bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paytrack/services/api_service.dart';
import 'package:paytrack/widgets/status_badge.dart';
import 'package:paytrack/widgets/paytrack_app_bar.dart';

void main() {
  group('CurrencyFormatter Tests', () {
    test('formats numbers as Indian Rupees', () {
      expect(CurrencyFormatter.format(50), '₹50');
      expect(CurrencyFormatter.format(12840), '₹12,840');
      expect(CurrencyFormatter.format(184500), '₹1,84,500');
      expect(CurrencyFormatter.format(0), '₹0');
    });
  });

  group('API Model Serialization Tests', () {
    test('ApiTransaction.fromJson deserializes properly', () {
      final json = {
        'transaction_id': 'txn_123',
        'merchant_id': 'merchant_1',
        'customer_name': 'Test Customer',
        'item': 'Masala Chai',
        'quantity': 2,
        'amount': 40.0,
        'created_at': '2026-09-02T10:00:00Z',
        'status': 'PAID',
        'paid_at': '2026-09-02T10:01:00Z',
        'payment_id': 'pay_456',
      };

      final txn = ApiTransaction.fromJson(json);
      expect(txn.transactionId, 'txn_123');
      expect(txn.merchantId, 'merchant_1');
      expect(txn.customerName, 'Test Customer');
      expect(txn.item, 'Masala Chai');
      expect(txn.quantity, 2);
      expect(txn.amount, 40.0);
      expect(txn.status, 'PAID');
      expect(txn.paymentId, 'pay_456');

      final appTxn = txn.toAppTransaction();
      expect(appTxn.id, 'txn_123');
      expect(appTxn.name, 'Test Customer');
      expect(appTxn.amount, 40.0);
      expect(appTxn.status, PaymentStatus.paid);
    });

    test('ApiTodaySummary.fromJson deserializes properly', () {
      final json = {
        'date': '2026-09-02',
        'merchant_id': 'merchant_1',
        'total_transactions': 10,
        'paid_count': 8,
        'pending_count': 2,
        'total_paid_amount': 2400.0,
        'total_pending_amount': 350.0,
      };

      final summary = ApiTodaySummary.fromJson(json);
      expect(summary.date, '2026-09-02');
      expect(summary.totalTransactions, 10);
      expect(summary.paidCount, 8);
      expect(summary.pendingCount, 2);
      expect(summary.totalPaidAmount, 2400.0);
      expect(summary.totalPendingAmount, 350.0);
    });
  });

  group('Widget Tests', () {
    testWidgets('StatusBadge renders correctly for paid and pending', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StatusBadge(status: PaymentStatus.paid),
                StatusBadge(status: PaymentStatus.pending),
                StatusBadge(status: PaymentStatus.needsReview),
              ],
            ),
          ),
        ),
      );

      expect(find.text('PAID'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
      expect(find.text('NEEDS REVIEW'), findsOneWidget);
    });

    testWidgets('PayTrackAppBar renders PayTrack branding without offline ready badge', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PayTrackAppBar(),
          ),
        ),
      );

      expect(find.byType(PayTrackAppBar), findsOneWidget);
      // Offline ready badge should NOT be present on top
      expect(find.text('OFFLINE READY'), findsNothing);
    });

    testWidgets('PayTrackAppBar renders trailing widget when provided', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PayTrackAppBar(trailing: Text('Action')),
          ),
        ),
      );

      expect(find.text('Action'), findsOneWidget);
    });

    testWidgets('AppCard renders child and fires onTap', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCard(
              onTap: () => tapped = true,
              child: const Text('Card Content'),
            ),
          ),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
      await tester.tap(find.text('Card Content'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('AppBottomNav renders 5 tabs and triggers callback on tap', (tester) async {
      int selectedTab = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNav(
              currentIndex: selectedTab,
              onTap: (index) => selectedTab = index,
            ),
          ),
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Customers'), findsOneWidget);
      expect(find.byIcon(Icons.add_shopping_cart_rounded), findsOneWidget);

      // Tap Transactions tab (index 1)
      await tester.tap(find.text('Transactions'));
      await tester.pump();
      expect(selectedTab, 1);

      // Tap Insights tab (index 3)
      await tester.tap(find.text('Insights'));
      await tester.pump();
      expect(selectedTab, 3);
    });
  });

  group('Clean Slate Offline Service Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('ApiService starts with 100% clean data — no old transactions or old customers', () async {
      final isHealthy = await ApiService.healthCheck();
      expect(isHealthy, isTrue);

      final txns = await ApiService.fetchTransactions();
      expect(txns.isEmpty, isTrue);

      final todaySummary = await ApiService.fetchTodaySummary();
      expect(todaySummary.totalTransactions, 0);
      expect(todaySummary.totalPaidAmount, 0.0);

      final insights = await ApiService.fetchInsights(days: 7);
      expect(insights.periodDays, 7);
      expect(insights.dailyRevenue.length, 7);
      expect(insights.totalRevenue, 0.0);
      expect(insights.transactionCount, 0);
    });

    test('ApiService creates a new transaction locally with product and customer', () async {
      final newTxn = await ApiService.createTransaction(
        item: 'Notebook x2',
        quantity: 2,
        amount: 240.0,
        customerName: 'New Customer',
      );

      expect(newTxn.item, 'Notebook x2');
      expect(newTxn.amount, 240.0);
      expect(newTxn.customerName, 'New Customer');
      expect(newTxn.status, 'PENDING');

      final all = await ApiService.fetchTransactions();
      expect(all.length, 1);
      expect(all.first.item, 'Notebook x2');
      expect(all.first.customerName, 'New Customer');
    });

    test('ApiService local raw SMS parser auto-matches payment', () async {
      // Create a pending transaction for ₹500
      final pending = await ApiService.createTransaction(
        item: 'Rice bag (5kg) x1',
        quantity: 1,
        amount: 500.0,
        customerName: 'Test Buyer',
      );

      const sms = 'Rs.500.00 credited to your A/c ...1122 on today. UPI Ref 998877665544';
      final result = await ApiService.submitRawPayment(message: sms);

      expect(result['matched_transaction'], isNotNull);
      final matchedJson = result['matched_transaction'] as Map<String, dynamic>;
      expect(matchedJson['transaction_id'], pending.transactionId);
      expect(matchedJson['status'], 'PAID');
    });
  });
}
