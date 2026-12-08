import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/auth_footer.dart';
import '../models/avatar_rules.dart';
import '../providers/profile_provider.dart';
import '../services/profile_error_mapper.dart';
import '../widgets/profile_photo_picker.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() =>
      _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _picker = ImagePicker();

  Uint8List? _photoBytes;
  String? _photoContentType;
  String? _photoProblem;
  String? _takenUsername;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _displayNameController.text = user?.fullName ?? '';
    _usernameController.text = user?.username ?? '';

    Future.microtask(() {
      if (mounted) {
        ref.read(profileProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) {
        return;
      }

      final bytes = await file.readAsBytes();
      final contentType = file.mimeType ??
          AvatarRules.contentTypeForPath(file.path) ??
          'application/octet-stream';
      final problem = AvatarRules.check(
        contentType: contentType,
        sizeInBytes: bytes.length,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        if (problem != null) {
          _photoProblem = profileException(problem).message;
          return;
        }
        _photoBytes = bytes;
        _photoContentType = contentType;
        _photoProblem = null;
      });
    } on Exception {
      if (!mounted) {
        return;
      }
      setState(() {
        _photoProblem = 'Could not open your photos. Please try again.';
      });
    }
  }

  String? _validateUsername(String? value) {
    final text = value?.trim() ?? '';
    if (_takenUsername != null && text.toLowerCase() == _takenUsername) {
      return 'That username is already taken.';
    }
    return Validators.username(value);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final username = _usernameController.text.trim();
    final notifier = ref.read(profileProvider.notifier);

    setState(() => _checking = true);
    final available = await notifier.isUsernameAvailable(username);
    if (!mounted) {
      return;
    }
    setState(() => _checking = false);

    if (!available) {
      setState(() => _takenUsername = username.toLowerCase());
      _formKey.currentState?.validate();
      return;
    }

    await notifier.createProfile(
      username: username,
      displayName: _displayNameController.text.trim(),
      bio: _bioController.text.trim(),
      photoBytes: _photoBytes,
      photoContentType: _photoContentType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final error = profileState.error;
    final isBusy = profileState.isBusy || _checking;
    final photoProblem = _photoProblem;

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
                      'Make it yours',
                      style: AppTextStyles.headline.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Add a photo and tell the community a little about '
                      'yourself.',
                      style: AppTextStyles.tagline.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: ProfilePhotoPicker(
                        photoBytes: _photoBytes,
                        onTap: _pickPhoto,
                      ),
                    ),
                    if (photoProblem != null) ...[
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Center(
                          child: Text(
                            photoProblem,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.coral,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 36),
                    Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        children: [
                          AppTextField(
                            controller: _displayNameController,
                            hintText: 'Display name',
                            validator: Validators.displayName,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: AppSpacing.fieldGap),
                          AppTextField(
                            controller: _usernameController,
                            hintText: 'Username',
                            validator: _validateUsername,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: AppSpacing.fieldGap),
                          AppTextField(
                            controller: _bioController,
                            hintText: 'Short bio',
                            validator: Validators.bio,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(
                                Validators.maxBioLength,
                              ),
                            ],
                            minLines: 1,
                            maxLines: 3,
                            onSubmitted: (_) => _submit(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    AppButton(
                      label: 'Continue',
                      isLoading: isBusy,
                      onPressed: _submit,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 16),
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
                    ],
                    const SizedBox(height: 24),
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