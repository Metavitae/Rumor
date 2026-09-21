import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/happening.dart';

/// Reads happenings for a business. Read-only, like gossip: the app never
/// creates or edits them.
class HappeningsRepository {
  HappeningsRepository(this._client);

  final SupabaseClient _client;

  /// Returns an empty list if the table is missing or unreadable — a card
  /// should still render its gossip when happenings can't be loaded.
  Future<List<Happening>> fetchForBusiness(String businessId) async {
    try {
      final rows = await _client
          .from('happenings')
          .select()
          .eq('business_id', businessId)
          .order('last_activity_at', ascending: false);
      return rows.map(Happening.fromMap).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}
