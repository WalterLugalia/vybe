import '../../../core/errors/app_exception.dart';
import '../models/interest.dart';

class InterestState {
  const InterestState({
    this.interests = const [],
    this.selectedIds = const {},
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  final List<Interest> interests;
  final Set<int> selectedIds;
  final bool isLoading;
  final bool isSaving;
  final AppException? error;

  InterestState copyWith({
    List<Interest>? interests,
    Set<int>? selectedIds,
    bool? isLoading,
    bool? isSaving,
    AppException? error,
    bool clearError = false,
  }) {
    return InterestState(
      interests: interests ?? this.interests,
      selectedIds: selectedIds ?? this.selectedIds,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}