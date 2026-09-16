import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/business.dart';
import '../models/confidante.dart';
import '../services/confidante_repository.dart';

/// Confidante screen (build order step 7). Unstyled on purpose — visual
/// design comes from Claude Design separately.
class ConfidanteScreen extends StatefulWidget {
  const ConfidanteScreen({super.key, required this.business});

  final Business business;

  @override
  State<ConfidanteScreen> createState() => _ConfidanteScreenState();
}

class _ConfidanteScreenState extends State<ConfidanteScreen> {
  final _repository = ConfidanteRepository(Supabase.instance.client);

  bool _loading = true;
  String? _error;
  List<ConfidanteTip> _tips = const [];
  Map<String, List<ConfidanteReaction>> _reactionsByTip = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tips = await _repository.fetchTipsForBusiness(widget.business.id);
      final reactions = await _repository.fetchReactions(
        tips.map((t) => t.id).toList(),
      );
      final grouped = <String, List<ConfidanteReaction>>{};
      for (final reaction in reactions) {
        grouped.putIfAbsent(reaction.confidanteTipId, () => []).add(reaction);
      }
      if (!mounted) return;
      setState(() {
        _tips = tips;
        _reactionsByTip = grouped;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load Confidante tips: $e';
        _loading = false;
      });
    }
  }

  Future<void> _react(
    ConfidanteTip tip,
    ReactionKind reaction, {
    String? counterRemark,
  }) async {
    try {
      await _repository.react(
        confidanteTipId: tip.id,
        reaction: reaction,
        counterRemarkText: counterRemark,
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save your reaction: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Confidantes — ${widget.business.name}')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!));
    if (_tips.isEmpty) {
      return const Center(child: Text('No Confidante tips here yet.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _tips.length,
        itemBuilder: (context, index) {
          final tip = _tips[index];
          final reactions = _reactionsByTip[tip.id] ?? const [];
          return _ConfidanteTipCard(
            tip: tip,
            reactions: reactions,
            currentUserId: Supabase.instance.client.auth.currentUser?.id,
            onReact: (reaction, counterRemark) =>
                _react(tip, reaction, counterRemark: counterRemark),
          );
        },
      ),
    );
  }
}

class _ConfidanteTipCard extends StatefulWidget {
  const _ConfidanteTipCard({
    required this.tip,
    required this.reactions,
    required this.currentUserId,
    required this.onReact,
  });

  final ConfidanteTip tip;
  final List<ConfidanteReaction> reactions;
  final String? currentUserId;
  final void Function(ReactionKind reaction, String? counterRemark) onReact;

  @override
  State<_ConfidanteTipCard> createState() => _ConfidanteTipCardState();
}

class _ConfidanteTipCardState extends State<_ConfidanteTipCard> {
  bool _showCounterField = false;
  final _counterController = TextEditingController();

  @override
  void dispose() {
    _counterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agreeCount =
        widget.reactions.where((r) => r.reaction == ReactionKind.agree).length;
    final disputeCount = widget.reactions
        .where((r) => r.reaction == ReactionKind.dispute)
        .length;
    final meter = computeReactionMeter(agreeCount, disputeCount);

    ReactionKind? myReaction;
    if (widget.currentUserId != null) {
      final mine =
          widget.reactions.where((r) => r.userId == widget.currentUserId);
      if (mine.isNotEmpty) myReaction = mine.first.reaction;
    }

    final meterColor = switch (meter) {
      ReactionMeterMood.green => Colors.green,
      ReactionMeterMood.yellow => Colors.orange,
      ReactionMeterMood.red => Colors.red,
      ReactionMeterMood.notEnoughData => Colors.grey,
    };
    final meterLabel = meter == ReactionMeterMood.notEnoughData
        ? 'Not enough reactions yet'
        : '$agreeCount agree / $disputeCount dispute';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.tip.confidanteRole == null
                  ? widget.tip.confidanteName
                  : '${widget.tip.confidanteName} · ${widget.tip.confidanteRole}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(widget.tip.veroRetelling),
            const SizedBox(height: 8),
            Row(
              children: [
                CircleAvatar(backgroundColor: meterColor, radius: 6),
                const SizedBox(width: 6),
                Text(meterLabel),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton(
                  onPressed: myReaction == ReactionKind.agree
                      ? null
                      : () => widget.onReact(ReactionKind.agree, null),
                  child: const Text('Agree'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => setState(() => _showCounterField = true),
                  child: const Text('Dispute'),
                ),
              ],
            ),
            if (_showCounterField) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _counterController,
                decoration: const InputDecoration(
                  labelText: 'Counter-remark (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  final text = _counterController.text.trim();
                  widget.onReact(
                    ReactionKind.dispute,
                    text.isEmpty ? null : text,
                  );
                  setState(() => _showCounterField = false);
                },
                child: const Text('Submit dispute'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
