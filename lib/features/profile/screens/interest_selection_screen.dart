import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../../auth/widgets/auth_footer.dart';
import '../providers/interest_provider.dart';
import '../widgets/interest_chip.dart';

class InterestSelectionScreen extends ConsumerStatefulWidget {
  const InterestSelectionScreen({super.key});

  @override
  ConsumerState<InterestSelectionScreen> createState() =>
      _InterestSelectionScreenState();
}

class _InterestSelectionScreenState
    extends ConsumerState<InterestSelectionScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(interestProvider.notifier).clearError();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(interestProvider);
    final notifier = ref.read(interestProvider.notifier);
    final error = state.error;
    final loadFailed = error != null && state.interests.isEmpty;
    final saveError = loadFailed ? null : error;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 64),
                    Text(
                      'What are you into?',
                      style: AppTextStyles.headline.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Choose a few interests to shape your VYBE experience.',
                      style: AppTextStyles.tagline.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 48),
                    if (state.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Loading interests',
                          ),
                        ),
                      )
                    else if (loadFailed)
                      Column(
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error.message,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.coral,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: AppTextButton(
                              label: 'Try again',
                              onPressed: notifier.load,
                            ),
                          ),
                        ],
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.interests.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.fieldGap,
                          crossAxisSpacing: AppSpacing.fieldGap,
                          mainAxisExtent: 46,
                        ),
                        itemBuilder: (context, index) {
                          final interest = state.interests[index];
                          return InterestChip(
                            label: interest.name,
                            selected: state.selectedIds.contains(interest.id),
                            onTap: () => notifier.toggle(interest.id),
                          );
                        },
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: Column(
                children: [
                  if (saveError != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        saveError.message,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.coral,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  AppButton(
                    label: 'Continue',
                    isLoading: state.isSaving,
                    onPressed:
                        state.isLoading || loadFailed ? null : notifier.save,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const AuthFooter(),
          ],
        ),
      ),
    );
  }
}