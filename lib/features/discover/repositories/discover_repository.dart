import '../models/feed_item.dart';
import '../services/discover_service.dart';

class DiscoverRepository {
  DiscoverRepository(this._service);

  final DiscoverService _service;

  Future<List<FeedItem>> fetchPage({
    required int pageSize,
    FeedCursor? cursor,
  }) {
    return _service.fetchPage(pageSize: pageSize, cursor: cursor);
  }
}