import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../models/business.dart';
import '../models/gossip.dart';
import '../services/app_language.dart';
import '../services/gossip_repository.dart';
import '../services/tts_service.dart';
import 'confidante_screen.dart';
import 'spill_screen.dart';

const _flavorLabelKeys = {
  'investigative': 'flavor_investigative',
  'dramatic': 'flavor_dramatic',
  'roast': 'flavor_roast',
  'geek': 'flavor_geek',
};

/// Gossip card screen (build order step 5). Unstyled on purpose — visual
/// design comes from Claude Design separately. Read-only: the app never
/// generates gossip content itself.
class GossipCardScreen extends StatefulWidget {
  const GossipCardScreen({super.key, required this.business});

  final Business business;

  @override
  State<GossipCardScreen> createState() => _GossipCardScreenState();
}

class _GossipCardScreenState extends State<GossipCardScreen> {
  final _repository = GossipRepository(Supabase.instance.client);
  final _tts = TtsService();

  String? _flavor;
  late final Future<List<GossipItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _repository.fetchForBusiness(widget.business.id);
    _repository.nextFlavor('gossip_card').then((flavor) {
      if (!mounted) return;
      setState(() => _flavor = flavor);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguage.current,
      builder: (context, language, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.business.name),
            actions: [
              IconButton(
                tooltip: t('confidantes_tooltip', language),
                icon: const Icon(Icons.people_outline),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ConfidanteScreen(business: widget.business),
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SpillScreen(business: widget.business),
              ),
            ),
            label: Text(t('spill_action', language)),
            icon: const Icon(Icons.chat_bubble_outline),
          ),
          body: Column(
            children: [
              _buildLanguageSelector(language),
              Expanded(
                child: _flavor == null
                    ? const Center(child: CircularProgressIndicator())
                    : FutureBuilder<List<GossipItem>>(
                        future: _future,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState != ConnectionState.done) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                '${t('could_not_load_gossip', language)}: '
                                '${snapshot.error}',
                              ),
                            );
                          }
                          final items = snapshot.data ?? const [];
                          if (items.isEmpty) {
                            return Center(child: Text(t('no_gossip', language)));
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: items.length,
                            itemBuilder: (context, index) => _GossipCard(
                              item: items[index],
                              language: language,
                              flavor: _flavor!,
                              tts: _tts,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLanguageSelector(String language) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('EN'),
                selected: language == 'en',
                onSelected: (_) => AppLanguage.current.value = 'en',
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('ES'),
                selected: language == 'es',
                onSelected: (_) => AppLanguage.current.value = 'es',
              ),
            ],
          ),
          if (_flavor != null) ...[
            const SizedBox(height: 8),
            Text(
              _flavorLabelKeys.containsKey(_flavor)
                  ? t(_flavorLabelKeys[_flavor]!, language)
                  : _flavor!,
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }
}

class _GossipCard extends StatelessWidget {
  const _GossipCard({
    required this.item,
    required this.language,
    required this.flavor,
    required this.tts,
  });

  final GossipItem item;
  final String language;
  final String flavor;
  final TtsService tts;

  @override
  Widget build(BuildContext context) {
    final moodColor = switch (item.mood) {
      GossipMood.green => Colors.green,
      GossipMood.yellow => Colors.orange,
      GossipMood.red => Colors.red,
    };
    final variant = item.variantFor(language: language, flavor: flavor);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: moodColor, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.headline ?? '(no headline)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: t('play_narration', language),
                  icon: const Icon(Icons.volume_up),
                  onPressed: variant == null
                      ? null
                      : () => tts.speak(
                            variant.scriptText,
                            pitch: variant.ttsPitch,
                            rate: variant.ttsRate,
                          ),
                ),
                if (item.isSponsored)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Chip(label: Text(t('sponsored', language))),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(variant?.scriptText ?? t('no_script', language)),
          ],
        ),
      ),
    );
  }
}
