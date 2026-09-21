import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../models/business.dart';
import '../services/app_language.dart';
import '../services/app_narration.dart';
import '../services/business_repository.dart';
import '../services/compass_math.dart';
import '../services/heading_service.dart';
import '../theme.dart';
import '../widgets/vero_mark.dart';
import 'gossip_card_screen.dart';

enum _LoadState { loading, needsPermission, locationServiceDisabled, ready, error }

const double _ringSize = 298;
const double _dotRadius = _ringSize / 2 - 34 / 2;
const double _nearbyRadiusMeters = 5000;
const double _plateTilt = 0.95; // radians, about 54 degrees

/// Camera HUD — the app's home screen (design spec screen 03). Live camera
/// with a compass ring of anonymous mood dots. No distances, no spot names:
/// the walk is the mechanic. Tapping a dot opens that business's gossip card;
/// the card screen holds its business fixed, so the target stays locked until
/// the user backs out.
class CameraHudScreen extends StatefulWidget {
  const CameraHudScreen({super.key});

  @override
  State<CameraHudScreen> createState() => _CameraHudScreenState();
}

class _CameraHudScreenState extends State<CameraHudScreen>
    with SingleTickerProviderStateMixin {
  final _repository = BusinessRepository(Supabase.instance.client);

  _LoadState _state = _LoadState.loading;
  String? _errorMessage;
  List<Business> _businesses = const [];
  Position? _position;
  double? _heading;
  CameraController? _cameraController;
  StreamSubscription<Position>? _positionSub;
  StreamSubscription<double>? _headingSub;
  late final AnimationController _sweep;

  @override
  void initState() {
    super.initState();
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4800),
    );
    _load();
    _initCamera();
    _headingSub = headingStream().listen(_onHeading);
  }

  void _onHeading(double raw) {
    final current = _heading;
    if (current == null) {
      setState(() => _heading = raw);
      return;
    }
    // Smooth sensor jitter, wrap-aware (359 -> 1 must not swing through 180).
    final next = normalizeDegrees(current + angleDelta(current, raw) * 0.25);
    if (angleDelta(current, next).abs() < 0.5) return;
    setState(() => _heading = next);
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _cameraController = controller);
    } catch (_) {
      // Camera is a visual skin, not required — the compass works without it.
    }
  }

  Future<void> _load() async {
    setState(() => _state = _LoadState.loading);

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!mounted) return;
      setState(() => _state = _LoadState.locationServiceDisabled);
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      setState(() => _state = _LoadState.needsPermission);
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition();
      final businesses = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _position = position;
        _businesses = businesses;
        _state = _LoadState.ready;
      });
      await _positionSub?.cancel();
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen((p) {
        if (mounted) setState(() => _position = p);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _state = _LoadState.error;
      });
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _headingSub?.cancel();
    _cameraController?.dispose();
    _sweep.dispose();
    super.dispose();
  }

  List<_Spot> _spots() {
    final position = _position;
    if (position == null) return const [];
    final spots = <_Spot>[];
    for (final b in _businesses) {
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        b.lat,
        b.lng,
      );
      if (distance > _nearbyRadiusMeters) continue;
      spots.add(
        _Spot(
          business: b,
          distanceMeters: distance,
          bearing: Geolocator.bearingBetween(
            position.latitude,
            position.longitude,
            b.lat,
            b.lng,
          ),
        ),
      );
    }
    spots.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return spots;
  }

  void _openCard(Business business) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GossipCardScreen(business: business)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final camera = _cameraController;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }

    return ValueListenableBuilder<String>(
      valueListenable: AppLanguage.current,
      builder: (context, language, _) {
        return Scaffold(
          backgroundColor: RumorColors.ink,
          body: Stack(
            children: [
              if (camera != null && camera.value.isInitialized)
                Positioned.fill(child: CameraPreview(camera))
              else
                const Positioned.fill(child: ColoredBox(color: RumorColors.ink)),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.fromRGBO(12, 5, 18, .72),
                        Color.fromRGBO(12, 5, 18, 0),
                        Color.fromRGBO(12, 5, 18, 0),
                        Color.fromRGBO(12, 5, 18, .88),
                      ],
                      stops: [0, .26, .52, 1],
                    ),
                  ),
                ),
              ),
              SafeArea(child: _buildContent(language)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(String language) {
    switch (_state) {
      case _LoadState.loading:
        return const Center(
          child: CircularProgressIndicator(color: RumorColors.pink),
        );
      case _LoadState.locationServiceDisabled:
        return _MessageWithRetry(
          message: t('hud_location_off', language),
          retryLabel: t('retry', language),
          onRetry: _load,
        );
      case _LoadState.needsPermission:
        return _MessageWithRetry(
          message: t('hud_needs_permission', language),
          retryLabel: t('retry', language),
          onRetry: _load,
        );
      case _LoadState.error:
        return _MessageWithRetry(
          message: '${t('hud_error', language)}: $_errorMessage',
          retryLabel: t('retry', language),
          onRetry: _load,
        );
      case _LoadState.ready:
        final spots = _spots();
        return _buildHud(language, spots);
    }
  }

  Widget _buildHud(String language, List<_Spot> spots) {
    final heading = _heading ?? 0;
    return Stack(
      children: [
        Align(
          alignment: Alignment.center,
          child: _CompassRing(
            sweep: _sweep,
            spots: spots,
            heading: heading,
            onTapSpot: (spot) => _openCard(spot.business),
          ),
        ),
        // Temporary test readout: proves whether the compass sensor is
        // sending anything. Remove once the compass is confirmed on-device.
        Align(
          alignment: const Alignment(0, .78),
          child: Text(
            _heading == null
                ? 'no compass signal'
                : 'heading ${_heading!.round()}\u00B0',
            style: RumorText.body(12, color: RumorColors.textMuted),
          ),
        ),
        Positioned(
          top: 12,
          left: 20,
          child: _NearbyPill(
            count: spots.length,
            suffix: t('hud_nearby', language),
          ),
        ),
        Positioned(
          top: 12,
          right: 20,
          child: ValueListenableBuilder<bool>(
            valueListenable: AppNarration.enabled,
            builder: (context, on, _) => _NarrationPill(
              on: on,
              label: t(on ? 'hud_vero_on' : 'hud_muted', language),
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Feed handle: a bare count, never the first card's content.
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: RumorColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${spots.length} ${t('hud_rumors_nearby', language)}',
                style: RumorText.body(
                  12,
                  color: RumorColors.textMuted,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              _Toolbar(language: language),
            ],
          ),
        ),
      ],
    );
  }
}

class _Spot {
  const _Spot({
    required this.business,
    required this.distanceMeters,
    required this.bearing,
  });

  final Business business;
  final double distanceMeters;
  final double bearing;
}

class _CompassRing extends StatelessWidget {
  const _CompassRing({
    required this.sweep,
    required this.spots,
    required this.heading,
    required this.onTapSpot,
  });

  final Animation<double> sweep;
  final List<_Spot> spots;
  final double heading;
  final void Function(_Spot spot) onTapSpot;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _ringSize,
      height: _ringSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Viewed at an angle like a physical compass plate, so it reads as
          // a 3D object with an orientation rather than a flat radar icon.
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateX(_plateTilt),
            child: _tiltedPlate(),
          ),
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color.fromRGBO(21, 10, 32, .66),
                  border: Border.all(
                    color: const Color.fromRGBO(255, 79, 163, .5),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.explore,
                  color: RumorColors.pink,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tiltedPlate() {
    return SizedBox(
      width: _ringSize,
      height: _ringSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color.fromRGBO(201, 184, 218, .28),
                width: 1.5,
              ),
            ),
          ),
          Positioned.fill(
            left: 34,
            top: 34,
            right: 34,
            bottom: 34,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color.fromRGBO(201, 184, 218, .16),
                ),
              ),
            ),
          ),
          _CompassPlate(heading: heading),
          // Live-sweep: exists only to signal "this is live".
          RotationTransition(
            turns: sweep,
            child: Container(
              width: _ringSize,
              height: _ringSize,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    Color.fromRGBO(255, 79, 163, 0),
                    Color.fromRGBO(255, 79, 163, 0),
                    Color.fromRGBO(255, 79, 163, .30),
                    Color.fromRGBO(255, 79, 163, .60),
                  ],
                  stops: [0, .8333, .9167, 1],
                ),
              ),
            ),
          ),
          for (var i = 0; i < spots.length; i++)
            _dot(spots[i], isNearest: i == 0),
        ],
      ),
    );
  }

  Widget _dot(_Spot spot, {required bool isNearest}) {
    final badge = spot.business.badge;
    final color = RumorColors.forBadge(badge);
    final hasData = badge != BusinessBadge.notEnoughData;
    final size = !hasData ? 9.0 : (isNearest ? 16.0 : 13.0);
    final relative = (spot.bearing - heading) * math.pi / 180;
    final offset = Offset(math.sin(relative), -math.cos(relative)) * _dotRadius;

    return Transform.translate(
      offset: offset,
      child: Semantics(
        button: true,
        label: 'Rumor nearby',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTapSpot(spot),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Center(
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: hasData
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: isNearest ? .75 : .6),
                            blurRadius: isNearest ? 14 : 12,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fixed reference points for the ring: tick marks plus N/E/S/W tied to real
/// heading. The plate turns opposite to the phone, so N always points at true
/// north; dots are placed by bearing relative to the phone, so a dot due north
/// sits on the N marker.
class _CompassPlate extends StatelessWidget {
  const _CompassPlate({required this.heading});

  final double heading;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -heading * math.pi / 180,
      child: SizedBox(
        width: _ringSize,
        height: _ringSize,
        child: CustomPaint(painter: _PlatePainter()),
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  static const _cardinals = ['N', 'E', 'S', 'W'];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.width / 2 - 2;
    final tick = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var deg = 0; deg < 360; deg += 10) {
      final isCardinal = deg % 90 == 0;
      final isMajor = deg % 30 == 0;
      final length = isCardinal ? 14.0 : (isMajor ? 10.0 : 6.0);
      tick
        ..strokeWidth = isCardinal ? 2.4 : 1.2
        ..color = deg == 0
            ? RumorColors.pink
            : const Color.fromRGBO(201, 184, 218, .55);
      final a = deg * math.pi / 180;
      final dir = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(center + dir * (outer - length), center + dir * outer, tick);
    }

    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final isNorth = i == 0;
      final painter = TextPainter(
        text: TextSpan(
          text: _cardinals[i],
          style: RumorText.body(
            18,
            color: isNorth ? RumorColors.pink : Colors.white,
            weight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(a);
      // Letters sit just inside the ticks and stay upright on the plate.
      canvas.translate(-painter.width / 2, -(outer - 38) - painter.height / 2);
      painter.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: padding,
          color: const Color.fromRGBO(21, 10, 32, .72),
          child: child,
        ),
      ),
    );
  }
}

class _NearbyPill extends StatelessWidget {
  const _NearbyPill({required this.count, required this.suffix});

  final int count;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return _GlassPill(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const VeroMark(size: 24),
          const SizedBox(width: 8),
          Text('$count $suffix', style: RumorText.display(13)),
        ],
      ),
    );
  }
}

class _NarrationPill extends StatefulWidget {
  const _NarrationPill({required this.on, required this.label});

  final bool on;
  final String label;

  @override
  State<_NarrationPill> createState() => _NarrationPillState();
}

class _NarrationPillState extends State<_NarrationPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = widget.on ? RumorColors.pink : RumorColors.textFaint;
    return _GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween<double>(begin: .45, end: 1).animate(
              CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
            ),
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.label,
            style: RumorText.body(
              11,
              color: RumorColors.textMuted,
              weight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom toolbar. Flavor is server-driven (decided 2026-09-16), so there is
/// deliberately no flavor button here.
class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.language});

  final String language;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 72,
          padding: const EdgeInsets.all(10),
          color: const Color.fromRGBO(21, 10, 32, .82),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Semantics(
                button: true,
                label: t('hud_language', language),
                child: GestureDetector(
                  onTap: () => AppLanguage.current.value =
                      language == 'en' ? 'es' : 'en',
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: RumorColors.surface2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      language.toUpperCase(),
                      style: RumorText.display(16),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: AppNarration.enabled,
                builder: (context, on, _) => Semantics(
                  button: true,
                  label: t('hud_narration', language),
                  child: GestureDetector(
                    onTap: () => AppNarration.enabled.value = !on,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: on ? RumorColors.pink : RumorColors.surface2,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        on ? Icons.volume_up : Icons.volume_off,
                        color: on ? RumorColors.ink : RumorColors.textDim,
                        size: 24,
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
  }
}

class _MessageWithRetry extends StatelessWidget {
  const _MessageWithRetry({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: RumorText.body(15, color: RumorColors.textMuted),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: RumorColors.pink,
                  foregroundColor: RumorColors.ink,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                ),
                onPressed: onRetry,
                child: Text(retryLabel, style: RumorText.display(16, color: RumorColors.ink)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
