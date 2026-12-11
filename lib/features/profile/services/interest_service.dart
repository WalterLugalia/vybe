import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/interest.dart';
import 'profile_error_mapper.dart';

class InterestService {
  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  Future<List<Interest>> fetchInterests() {
    return _run(() async {
      final rows = await _client.from('interests').select().order('sort_order');
      return rows.map(Interest.fromJson).toList();
    });
  }

  Future<void> saveMyInterests(List<int> interestIds) {
    return _run(() async {
      await _client.rpc(
        'set_my_interests',
        params: {'interest_ids': interestIds},
      );
    });
  }

  Future<R> _run<R>(Future<R> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw mapProfileError(error);
    }
  }
}