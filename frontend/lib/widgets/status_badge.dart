import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../theme/app_colors.dart';

/// A small colored dot + caps label reflecting a [PaymentStatus],
/// e.g. "● PAID" in green or "● NEEDS REVIEW" in red.
class StatusBadge extends StatelessWidget {
  final PaymentStatus status;
  final double fontSize;

  const StatusBadge({super.key, required this.status, this.fontSize = 11});

  static Color colorFor(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return AppColors.green;
      case PaymentStatus.partial:
        return AppColors.amber;
      case PaymentStatus.pending:
        return AppColors.amber;
      case PaymentStatus.needsReview:
        return AppColors.red;
    }
  }

  static String labelFor(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return 'PAID';
      case PaymentStatus.partial:
        return 'PARTIAL';
      case PaymentStatus.pending:
        return 'PENDING';
      case PaymentStatus.needsReview:
        return 'NEEDS REVIEW';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          labelFor(status),
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}
