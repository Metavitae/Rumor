import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/confidante.dart';

/// Reads published Confidante tips and their reactions, and writes the
/// signed-in user's own agree/dispute reaction. Never touches
/// vero_retelling or tip content itself — that's the weekly pipeline's
/// job, and counter_remark_retold/mood are populated by the shared Vero
/// engine server-side, not by this client.
class ConfidanteRepository {
  ConfidanteRepository(this._client);

  final SupabaseClient _client;

  Future<List<ConfidanteTip>> fetchTipsForBusiness(String businessId) async {
    final rows = await _client
        .from('confidante_tips')
        .select()
        .eq('business_id', businessId)
        .eq('is_published', true)
        .order('created_at', ascending: false);
    return rows.map(ConfidanteTip.fromMap).toList(growable: false);
  }

  Future<List<ConfidanteReaction>> fetchReactions(List<String> tipIds) async {
    if (tipIds.isEmpty) return const [];
    final rows = await _client
        .from('confidante_reactions')
        .select()
        .inFilter('confidante_tip_id', tipIds);
    return rows.map(ConfidanteReaction.fromMap).toList(growable: false);
  }

  /// Upserts on (confidante_tip_id, user_id) — one reaction per user per
  /// tip, changeable. NOTE: as of the 2026-09-14 RLS baseline,
  /// confidante_reactions only had an INSERT policy, not UPDATE; an
  /// upsert that hits the existing-row path will fail under RLS until
  /// that's added. Flagged back to Feed rather than worked around here.
  Future<void> react({
    required String confidanteTipId,
    required ReactionKind reaction,
    String? counterRemarkText,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Must be signed in to react.');
    }
    await _client.from('confidante_reactions').upsert(
      {
        'confidante_tip_id': confidanteTipId,
        'user_id': userId,
        'reaction': reaction == ReactionKind.agree ? 'agree' : 'dispute',
        'counter_remark_text': counterRemarkText,
      },
      onConflict: 'confidante_tip_id,user_id',
    );
  }
}
