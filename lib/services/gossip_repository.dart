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
}
