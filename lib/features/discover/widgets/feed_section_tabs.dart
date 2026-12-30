import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';

class FeedSectionTabs extends StatelessWidget {
  const FeedSectionTabs({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = AppTextStyles.button.copyWith(fontSize: 14);
    final destination = AppTextStyles.button.copyWith(
      fontSize: 13,
      color: AppColors.textPrimary,
    );

    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.feedScreenMargin + 6,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('For You', style: tab.copyWith(color: AppColors.primary)),
                const SizedBox(width: 24),
                Text(
                  'Following',
                  style: tab.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Text('Watch', style: destination),
                const SizedBox(width: 8),
                Text('Explore', style: destination),
                const SizedBox(width: 8),
                Text('Participate', style: destination),
              ],
            ),
          ],
        ),
      ),
    );
  }
}