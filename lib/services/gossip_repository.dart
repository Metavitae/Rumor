import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/gossip.dart';

/// Reads gossip content for a business. The app never generates or edits
/// gossip itself — that's the separate weekly Cowork pipeline's job; this
/// only reads what the pipeline already drafted and Chancla already
/// approved.
class GossipRepository {
  GossipRepository(this._client);

  final SupabaseClient _client;

  Future<List<GossipItem>> fetchForBusiness(String businessId) async {
    final rows = await _client
        .from('gossip_items')
        .select('*, gossip_variants(*)')
        .eq('business_id', businessId)
        .order('created_at', ascending: false);
    return rows.map(GossipItem.fromMap).toList(growable: false);
  }

  /// Advances the shared, server-side flavor rotation and returns the next
  /// flavor to show. Never compute this client-side — the rotation must
  /// stay correct under concurrent calls from different users.
  Future<String> nextFlavor(String counterName) {
    return _client.rpc(
      'next_vero_flavor',
      params: {'p_counter_name': counterName},
    ).then((value) => value as String);
  }
}
