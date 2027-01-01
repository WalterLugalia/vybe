import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../media/services/media_error_mapper.dart';

class ReactionService {
  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  Future<int> setLike({required String videoId, required bool liked}) async {
    try {
      final result = await _client.rpc(
        'set_video_like',
        params: {'p_video_id': videoId, 'p_liked': liked},
      );
      return (result as num).toInt();
    } catch (error) {
      throw mapMediaError(error);
    }
  }


    Future<bool> setSave({required String videoId, required bool saved}) async {
    try {
      final result = await _client.rpc(
        'set_video_save',
        params: {'p_video_id': videoId, 'p_saved': saved},
      );
      return result == true;
    } catch (error) {
      throw mapMediaError(error);
    }
  }
}