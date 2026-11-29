import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';
import '../providers/pending_verification_provider.dart';
import '../widgets/auth_footer.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _codeResent = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(authProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _codeResent = false);
    await ref
        .read(authProvider.notifier)
        .verifyEmail(_codeController.text.trim());
  }

  Future<void> _resend() async {
    FocusScope.of(context).unfocus();
    await ref.read(authProvider.notifier).resendVerificationCode();
    if (!mounted) {
      return;
    }
    setState(() => _codeResent = ref.read(authProvider).error == null);
  }

  void _changeEmail() {
    ref.read(pendingVerificationProvider.notifier).clear();
    if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final error = authState.error;
    final notice = error?.message ??
        (_codeResent ? 'We sent a new code to your email.' : null);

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
                      'Check your inbox',
                      style: AppTextStyles.headline.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Enter the 6-digit code we sent to your email address.',
                      style: AppTextStyles.tagline.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 48),
                    Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: AppTextField(
                        controller: _codeController,
                        hintText: '6-digit verification code',
                        validator: Validators.verificationCode,
                        autocorrect: false,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        autofillHints: const [AutofillHints.oneTimeCode],
                        onSubmitted: (_) => _verify(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    AppButton(
                      label: 'Verify',
                      isLoading: authState.isBusy,
                      onPressed: _verify,
                    ),
                    if (notice != null) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          notice,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption.copyWith(
                            color: error != null
                                ? AppColors.coral
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppTextButton(
                          label: 'Resend code',
                          onPressed: authState.isBusy ? null : _resend,
                        ),
                        const SizedBox(width: 8),
                        AppTextButton(
                          label: 'Change email',
                          onPressed: authState.isBusy ? null : _changeEmail,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const AuthFooter(),
          ],
        ),
      ),
    );
  }
}