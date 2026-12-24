import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../media/services/media_error_mapper.dart';
import '../models/feed_item.dart';

class DiscoverService {
  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  Future<List<FeedItem>> fetchPage({
    required int pageSize,
    FeedCursor? cursor,
  }) async {
    try {
      final rows = await _client.rpc(
        'get_discover_feed',
        params: {
          'page_size': pageSize,
          'cursor_published_at': cursor?.publishedAt.toUtc().toIso8601String(),
          'cursor_id': cursor?.id,
        },
      );
      return (rows as List)
          .map((row) => FeedItem.fromJson(row as Map<String, dynamic>))
          .toList();
    } catch (error) {
      throw mapMediaError(error);
    }
  }
}