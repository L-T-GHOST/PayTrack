import 'transaction.dart';

class Customer {
  final String id;
  final String name;
  final String initials;
  final double totalAmount;
  final double? dueAmount;
  final String lastTransactionTime;
  final PaymentStatus status;

  const Customer({
    required this.id,
    required this.name,
    required this.initials,
    required this.totalAmount,
    required this.lastTransactionTime,
    required this.status,
    this.dueAmount,
  });
}
