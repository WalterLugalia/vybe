import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../providers/media_upload_provider.dart';
import '../providers/upload_state.dart';

class UploadTestScreen extends ConsumerWidget {
  const UploadTestScreen({super.key});

  Future<void> _pickAndUpload(WidgetRef ref) async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (file == null) {
      return;
    }
    await ref.read(mediaUploadProvider.notifier).start(file.path);
  }

  String _statusText(UploadState state) {
    return switch (state.phase) {
      UploadPhase.initial => 'Choose a video to send to Mux.',
      UploadPhase.creatingSession => 'Preparing the upload…',
      UploadPhase.uploading => 'Uploading…',
      UploadPhase.completed =>
        'Uploaded. Video ID: ${state.videoId}. Check Mux for the asset.',
      UploadPhase.failed => 'The upload failed.',
      UploadPhase.cancelled => 'The upload was cancelled.',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mediaUploadProvider);
    final notifier = ref.read(mediaUploadProvider.notifier);
    final error = state.error;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 64),
              Text(
                'Upload test',
                style: AppTextStyles.headline.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Temporary screen. It is removed when the real Create flow '
                'is built.',
                style: AppTextStyles.tagline.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 48),
              Text(
                _statusText(state),
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              if (state.phase == UploadPhase.uploading ||
                  state.phase == UploadPhase.completed) ...[
                LinearProgressIndicator(value: state.progress),
                const SizedBox(height: 8),
                Text(
                  '${(state.progress * 100).round()}%',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error.message,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.coral,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              AppButton(
                label: 'Choose a video',
                isLoading: state.phase == UploadPhase.creatingSession,
                onPressed: state.isActive ? null : () => _pickAndUpload(ref),
              ),
              if (state.isActive)
                Center(
                  child: AppTextButton(label: 'Cancel', onPressed: notifier.cancel),
                ),
            ],
          ),
        ),
      ),
    );
  }
}