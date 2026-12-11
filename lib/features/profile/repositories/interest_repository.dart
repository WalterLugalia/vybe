import '../models/interest.dart';
import '../services/interest_service.dart';

class InterestRepository {
  InterestRepository(this._service);

  final InterestService _service;

  Future<List<Interest>> fetchInterests() => _service.fetchInterests();

  Future<void> saveMyInterests(List<int> interestIds) {
    return _service.saveMyInterests(interestIds);
  }
}