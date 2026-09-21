import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../models/business.dart';
import '../models/gossip.dart';
import '../models/happening.dart';
import '../services/app_language.dart';
import '../services/gossip_repository.dart';
import '../services/happenings_repository.dart';
import '../services/tts_service.dart';
import '../theme.dart';
import '../widgets/happening_widgets.dart';
import '../widgets/vero_mark.dart';
import 'confidante_screen.dart';
import 'spill_screen.dart';

const _flavorLabelKeys = {
  'investigative': 'flavor_investigative',
  'dramatic': 'flavor_dramatic',
  'roast': 'flavor_roast',
  'geek': 'flavor_geek',
};

const _alertDuration = Duration(milliseconds: 3000);

Color _moodColor(GossipMood mood) => switch (mood) {
      GossipMood.green => RumorColors.green,
      GossipMood.yellow => RumorColors.yellow,
      GossipMood.red => RumorColors.red,
    };

Color _moodBadgeText(GossipMood mood) => switch (mood) {
      GossipMood.green => RumorColors.green,
      GossipMood.yellow => RumorColors.yellow,
      GossipMood.red => const Color(0xFFFF6B74),
    };

String _moodKey(GossipMood mood) => switch (mood) {
      GossipMood.green => 'mood_green',
      GossipMood.yellow => 'mood_yellow',
      GossipMood.red => 'mood_red',
    };

/// Gossip card screen (design spec screen 04). Read-only: the app never
/// generates gossip content itself. The business is fixed for the life of
/// this screen, which is what keeps the compass target locked until the user
/// backs out.
class GossipCardScreen extends StatefulWidget {
  const GossipCardScreen({super.key, required this.business});

  final Business business;

  @override
  State<GossipCardScreen> createState() => _GossipCardScreenState();
}

class _GossipCardScreenState extends State<GossipCardScreen> {
  final _repository = GossipRepository(Supabase.instance.client);
  final _happeningsRepository = HappeningsRepository(Supabase.instance.client);
  final _tts = TtsService();

  String? _flavor;
  late final Future<List<GossipItem>> _future;
  late final Future<List<Happening>> _happeningsFuture;

  @override
  void initState() {
    super.initState();
    _future = _repository.fetchForBusiness(widget.business.id);
    _happeningsFuture =
        _happeningsRepository.fetchForBusiness(widget.business.id);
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
          backgroundColor: RumorColors.ink,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopRow(language),
                Expanded(child: _buildBody(language)),
                _buildActions(language),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopRow(String language) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.arrow_back,
            tooltip: 'Back',
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: RumorColors.surface2,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.explore, size: 14, color: RumorColors.pink),
                const SizedBox(width: 6),
                Text(
                  t('target_locked', language),
                  style: RumorText.body(
                    12,
                    color: RumorColors.textMuted,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(String language) {
    if (_flavor == null) {
      return const Center(
        child: CircularProgressIndicator(color: RumorColors.pink),
      );
    }
    return FutureBuilder<List<Object>>(
      future: Future.wait<Object>([_future, _happeningsFuture]),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(color: RumorColors.pink),
          );
        }
        if (snapshot.hasError) {
          return _CenteredMessage(
            '${t('could_not_load_gossip', language)}: ${snapshot.error}',
          );
        }
        final items = snapshot.data![0] as List<GossipItem>;
        final happenings = snapshot.data![1] as List<Happening>;
        final now = DateTime.now();
        final live = happenings.where((h) => h.isLive(now)).toList();
        final legends = happenings
            .where((h) => h.kind == HappeningKind.historical)
            .toList();
        if (items.isEmpty && live.isEmpty && legends.isEmpty) {
          return _CenteredMessage(t('no_gossip', language));
        }
        final children = <Widget>[
          for (final happening in live)
            HappeningNewsBox(happening: happening, language: language),
          for (final item in items)
            _GossipCard(
              business: widget.business,
              item: item,
              language: language,
              flavor: _flavor!,
              tts: _tts,
            ),
          for (final happening in legends)
            HappeningPolaroid(happening: happening, language: language),
        ];
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(height: 18),
          itemBuilder: (context, index) => children[index],
        );
      },
    );
  }

  Widget _buildActions(String language) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.people_outline,
            tooltip: t('confidantes_tooltip', language),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ConfidanteScreen(business: widget.business),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _RoundButton(
            label: language.toUpperCase(),
            tooltip: 'Language',
            onTap: () => AppLanguage.current.value =
                language == 'en' ? 'es' : 'en',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: RumorColors.pink,
                  foregroundColor: RumorColors.ink,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SpillScreen(business: widget.business),
                  ),
                ),
                child: Text(
                  t('spill_action', language),
                  style: RumorText.display(17, color: RumorColors.ink),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    this.icon,
    this.label,
    required this.tooltip,
    required this.onTap,
  });

  final IconData? icon;
  final String? label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: RumorColors.surface2,
            shape: BoxShape.circle,
            border: Border.all(color: RumorColors.border, width: 1.5),
          ),
          child: icon != null
              ? Icon(icon, color: Colors.white, size: 24)
              : Text(label ?? '', style: RumorText.display(15)),
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: RumorText.body(15, color: RumorColors.textMuted),
        ),
      ),
    );
  }
}

/// One gossip card. On arrival it plays its mood alert for exactly 3000ms,
/// then tears down to the static mood badge — nothing loops on a card the
/// user is reading. Under reduced motion, no animation runs and Red holds a
/// static vignette instead of strobing.
class _GossipCard extends StatefulWidget {
  const _GossipCard({
    required this.business,
    required this.item,
    required this.language,
    required this.flavor,
    required this.tts,
  });

  final Business business;
  final GossipItem item;
  final String language;
  final String flavor;
  final TtsService tts;

  @override
  State<_GossipCard> createState() => _GossipCardState();
}

class _GossipCardState extends State<_GossipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _alert = AnimationController(
    vsync: this,
    duration: _alertDuration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.of(context).disableAnimations) _alert.forward();
  }

  @override
  void dispose() {
    _alert.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final language = widget.language;
    final mood = item.mood;
    final color = _moodColor(mood);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final variant = item.variantFor(language: language, flavor: widget.flavor);
    final flavorLabel = _flavorLabelKeys.containsKey(widget.flavor)
        ? t(_flavorLabelKeys[widget.flavor]!, language)
        : widget.flavor;

    return AnimatedBuilder(
      animation: _alert,
      builder: (context, _) {
        final playing = _alert.isAnimating;
        final ms = _alert.value * _alertDuration.inMilliseconds;

        // Green: pulsing neon glow, 1200ms ease-in-out alternate.
        final glow = playing && mood == GossipMood.green
            ? 0.5 - 0.5 * math.cos(2 * math.pi * ms / 2400)
            : null;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: glow == null
                ? null
                : [
                    BoxShadow(
                      color: color.withValues(alpha: .45 + .40 * glow),
                      blurRadius: 10 + 24 * glow,
                      spreadRadius: -2 + 4 * glow,
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              decoration: BoxDecoration(
                color: RumorColors.surface,
                border: Border.all(color: color),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: _cardContent(variant, flavorLabel),
                  ),
                  if (mood == GossipMood.yellow && playing)
                    ..._yellowWaves(ms),
                  if (mood == GossipMood.red && (playing || reduceMotion))
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: reduceMotion
                              ? .40
                              : .26 +
                                  .30 *
                                      (0.5 -
                                          0.5 *
                                              math.cos(
                                                2 * math.pi * ms / 1240,
                                              )),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                radius: .9,
                                colors: [
                                  Color.fromRGBO(138, 12, 27, 0),
                                  Color.fromRGBO(138, 12, 27, .75),
                                  Color.fromRGBO(138, 12, 27, .95),
                                ],
                                stops: [.35, .78, 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Yellow: two amber bands sliding down the card, 2000ms linear, B delayed
  /// 700ms. (The final-14% glitch jitter from the spec is not built.)
  List<Widget> _yellowWaves(double ms) {
    Widget wave({
      required double delay,
      required double heightFraction,
      required double peakAlpha,
    }) {
      final f = ((ms - delay) / 2000).clamp(0.0, 1.0);
      if (f <= 0 || f >= 1) return const SizedBox.shrink();
      return Positioned.fill(
        child: IgnorePointer(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              final bandHeight = h * heightFraction;
              final top = h * (-1.2 + 4.4 * f);
              return Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: top,
                    height: bandHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            RumorColors.yellow.withValues(alpha: 0),
                            RumorColors.yellow.withValues(alpha: peakAlpha),
                            RumorColors.yellow.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    }

    return [
      wave(delay: 0, heightFraction: .34, peakAlpha: .30),
      wave(delay: 700, heightFraction: .22, peakAlpha: .18),
    ];
  }

  Widget _cardContent(GossipVariant? variant, String flavorLabel) {
    final item = widget.item;
    final language = widget.language;
    final color = _moodColor(item.mood);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                t(_moodKey(item.mood), language),
                style: RumorText.body(
                  11,
                  color: _moodBadgeText(item.mood),
                  weight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            if (item.isSponsored) ...[
              const SizedBox(width: 8),
              Text(
                t('sponsored', language),
                style: RumorText.body(
                  12,
                  color: RumorColors.textDim,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 13),
        Text(
          widget.business.name,
          style: RumorText.display(32).copyWith(height: 1.08),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(7, 7, 16, 7),
              decoration: BoxDecoration(
                color: RumorColors.surface2,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VeroMark(size: 26),
                  const SizedBox(width: 8),
                  Text('Vero', style: RumorText.display(13)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                '· $flavorLabel',
                style: RumorText.body(12, color: RumorColors.textFaint),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (item.headline != null) ...[
          Text(item.headline!, style: RumorText.display(20)),
          const SizedBox(height: 10),
        ],
        Text(
          variant?.scriptText ?? t('no_script', language),
          style: RumorText.body(17).copyWith(height: 1.55),
        ),
        const SizedBox(height: 18),
        Semantics(
          button: true,
          label: t('play_narration', language),
          child: GestureDetector(
            onTap: variant == null
                ? null
                : () => widget.tts.speak(
                      variant.scriptText,
                      pitch: variant.ttsPitch,
                      rate: variant.ttsRate,
                    ),
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: RumorColors.surface2,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.volume_up,
                color: variant == null ? RumorColors.textFaint : Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
