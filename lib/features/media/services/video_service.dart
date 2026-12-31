import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/video.dart';
import 'media_error_mapper.dart';

class VideoService {
  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  Future<List<Video>> fetchLatestPlayableVideos(
    String userId, {
    int limit = 2,
  }) async {
    try {
      final rows = await _client
          .from('videos')
          .select()
          .eq('user_id', userId)
          .inFilter('status', ['ready', 'published'])
          .order('created_at', ascending: false)
          .limit(limit);
      return rows.map(Video.fromJson).toList();
    } catch (error) {
      throw mapMediaError(error);
    }
  }
}