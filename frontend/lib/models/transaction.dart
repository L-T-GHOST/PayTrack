/// Status of a ledger transaction / payment.
enum PaymentStatus { paid, partial, pending, needsReview }

class AppTransaction {
  final String id;
  final String name;
  final double amount;
  final double? dueAmount;
  final String time;
  final PaymentStatus status;
  final String? item;      // product name
  final int? quantity;     // quantity
  final DateTime? createdAt; // actual timestamp for date grouping and sorting

  const AppTransaction({
    required this.id,
    required this.name,
    required this.amount,
    required this.time,
    required this.status,
    this.dueAmount,
    this.item,
    this.quantity,
    this.createdAt,
  });

  AppTransaction copyWith({
    String? name,
    double? amount,
    double? dueAmount,
    String? time,
    PaymentStatus? status,
    String? item,
    int? quantity,
    DateTime? createdAt,
  }) {
    return AppTransaction(
      id: id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueAmount: dueAmount ?? this.dueAmount,
      time: time ?? this.time,
      status: status ?? this.status,
      item: item ?? this.item,
      quantity: quantity ?? this.quantity,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
