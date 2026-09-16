import 'package:supabase_flutter/supabase_flutter.dart';

/// Writes raw items into user_submissions for the weekly pipeline to
/// triage. The app never classifies, approves, or publishes a submission
/// itself — that's the separate weekly Cowork pipeline plus Chancla's
/// review.
class SubmissionRepository {
  SubmissionRepository(this._client);

  final SupabaseClient _client;

  Future<void> submit({
    required String businessId,
    required String rawText,
    String? moodEmoji,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Must be signed in to submit.');
    }
    await _client.from('user_submissions').insert({
      'business_id': businessId,
      'raw_text': rawText,
      'mood_emoji': moodEmoji,
      'user_id': userId,
    });
  }
}
