import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/video.dart';
import 'media_error_mapper.dart';

class VideoService {
  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;
  Future<Video?> fetchLatestPlayable(String userId) async {
    try {
      final row =  await _client
      .from('videos')
      .select()
      .eq('user_id', userId)
      .inFilter('status', ['ready', 'published'])
      .order('created_at')
      .limit(1)
      .maybeSingle();
      return row == null? null : Video.fromJson(row);

    } catch (error){
      throw mapMediaError(error);
    }
  }
}