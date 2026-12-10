import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../repositories/interest_repository.dart';
import '../services/interest_service.dart';
import 'interest_state.dart';
import 'profile_provider.dart';

final interestServiceProvider = Provider<InterestService>(
  (ref) => InterestService(),
);

final interestRepositoryProvider = Provider<InterestRepository>((ref) {
  return InterestRepository(ref.watch(interestServiceProvider));
});

final interestProvider = NotifierProvider<InterestNotifier, InterestState>(
  InterestNotifier.new,
);

class InterestNotifier extends Notifier<InterestState> {
  InterestRepository get _repository => ref.read(interestRepositoryProvider);

  @override
  InterestState build() {
    Future.microtask(load);
    return const InterestState(isLoading: true);
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final interests = await _repository.fetchInterests();
      state = state.copyWith(interests: interests, isLoading: false);
    } on AppException catch (error) {
      state = state.copyWith(isLoading: false, error: error);
    }
  }

  void toggle(int interestId) {
    final selected = {...state.selectedIds};
    if (!selected.remove(interestId)) {
      selected.add(interestId);
    }
    state = state.copyWith(selectedIds: selected);
  }

  Future<void> save() async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await _repository.saveMyInterests(state.selectedIds.toList());
      await ref.read(profileProvider.notifier).load();
      state = state.copyWith(isSaving: false);
    } on AppException catch (error) {
      state = state.copyWith(isSaving: false, error: error);
    }
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = state.copyWith(clearError: true);
  }
}