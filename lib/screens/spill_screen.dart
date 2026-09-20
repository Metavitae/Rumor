import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../models/business.dart';
import '../services/app_language.dart';
import '../services/submission_repository.dart';

// Final five per Direct Instructions 2026-09-19: in love, shocked, dying
// laughing, unimpressed, suspicious.
const _moodEmojis = ['🥰', '😱', '🤣', '🙄', '👀'];

/// Spill sheet (build order step 6). Unstyled on purpose — visual design
/// comes from Claude Design separately. Writes a raw submission for the
/// weekly pipeline to triage; the app never classifies or publishes it.
class SpillScreen extends StatefulWidget {
  const SpillScreen({super.key, required this.business});

  final Business business;

  @override
  State<SpillScreen> createState() => _SpillScreenState();
}

class _SpillScreenState extends State<SpillScreen> {
  final _repository = SubmissionRepository(Supabase.instance.client);
  final _textController = TextEditingController();
  String? _selectedMood;
  bool _isSubmitting = false;
  String? _error;
  bool _submitted = false;

  Future<void> _submit() async {
    final language = AppLanguage.current.value;
    if (_textController.text.trim().isEmpty) {
      setState(() => _error = t('spill_empty_error', language));
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await _repository.submit(
        businessId: widget.business.id,
        rawText: _textController.text.trim(),
        moodEmoji: _selectedMood,
      );
      if (!mounted) return;
      setState(() => _submitted = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '${t('spill_submit_error', language)}: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguage.current,
      builder: (context, language, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${t('spill_title_prefix', language)} ${widget.business.name}',
            ),
          ),
          body: _submitted ? _buildThanks(language) : _buildForm(language),
        );
      },
    );
  }

  Widget _buildThanks(String language) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          t('spill_thanks', language),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildForm(String language) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _textController,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: t('spill_placeholder', language),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text(t('spill_mood_label', language)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _moodEmojis
                .map(
                  (emoji) => ChoiceChip(
                    label: Text(emoji, style: const TextStyle(fontSize: 20)),
                    selected: _selectedMood == emoji,
                    onSelected: (_) => setState(() => _selectedMood = emoji),
                  ),
                )
                .toList(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            child: Text(
              _isSubmitting
                  ? t('spill_submitting', language)
                  : t('spill_submit', language),
            ),
          ),
        ],
      ),
    );
  }
}
