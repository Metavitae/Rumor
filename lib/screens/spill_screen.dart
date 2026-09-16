import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/business.dart';
import '../services/submission_repository.dart';

const _moodEmojis = ['😊', '😐', '😠'];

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
    if (_textController.text.trim().isEmpty) {
      setState(() => _error = 'Say something first.');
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
      setState(() => _error = 'Could not submit: $e');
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
    return Scaffold(
      appBar: AppBar(title: Text('Spill — ${widget.business.name}')),
      body: _submitted ? _buildThanks() : _buildForm(),
    );
  }

  Widget _buildThanks() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          "Thanks for spilling. This goes into next week's round before "
          'anything publishes.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _textController,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: "What's the tea?",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Mood'),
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
            child: Text(_isSubmitting ? 'Submitting...' : 'Submit'),
          ),
        ],
      ),
    );
  }
}
