import '../services/reaction_service.dart';

class ReactionRepository {
  ReactionRepository(this._service);

  final ReactionService _service;

  Future<int> setLike(String videoId, {required bool liked}) {
    return _service.setLike(videoId: videoId, liked: liked);
  }
}