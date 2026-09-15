import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/business.dart';

/// Reads businesses for the nearby screen. The app never writes gossip
/// content itself — that's the separate weekly Cowork pipeline's job.
class BusinessRepository {
  BusinessRepository(this._client);

  final SupabaseClient _client;

  Future<List<Business>> fetchAll() async {
    final rows = await _client.from('businesses').select();
    return rows
        .map((row) => Business.fromMap(row))
        .toList(growable: false);
  }
}
