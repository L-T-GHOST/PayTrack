import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// The gold gradient progress bar under the PayTrack Credit Intelligence
/// score, with min/max range labels beneath it.
class CreditScoreBar extends StatelessWidget {
  final int score;
  final int min;
  final int max;

  const CreditScoreBar({
    super.key,
    required this.score,
    required this.min,
    required this.max,
  });

  @override
  Widget build(BuildContext context) {
    final pct = ((score - min) / (max - min)).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 8,
            color: AppColors.divider,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: pct,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.goldDark, AppColors.gold],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$min', style: AppTextStyles.small),
            Text('$max', style: AppTextStyles.small),
          ],
        ),
      ],
    );
  }
}
