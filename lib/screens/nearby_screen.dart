import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/business.dart';
import '../services/business_repository.dart';
import 'gossip_card_screen.dart';

enum _LoadState { loading, needsPermission, locationServiceDisabled, ready, error }

/// Camera/GPS "nearby spots" screen (build order step 4). Unstyled on
/// purpose — visual design comes from Claude Design separately. Per the
/// project's own lateral-thinking decision, the camera feed is a visual
/// skin over GPS proximity, not real computer-vision object recognition —
/// the nearest-spots list works fully without it.
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  final _repository = BusinessRepository(Supabase.instance.client);

  _LoadState _state = _LoadState.loading;
  String? _errorMessage;
  List<_NearbyBusiness> _nearby = const [];
  CameraController? _cameraController;

  @override
  void initState() {
    super.initState();
    _load();
    _initCamera();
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
      // Camera is a visual skin, not required — the list works without it.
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
      final nearby = businesses
          .map(
            (b) => _NearbyBusiness(
              business: b,
              distanceMeters: Geolocator.distanceBetween(
                position.latitude,
                position.longitude,
                b.lat,
                b.lng,
              ),
            ),
          )
          .toList()
        ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

      if (!mounted) return;
      setState(() {
        _nearby = nearby;
        _state = _LoadState.ready;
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
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _cameraController;
    return Scaffold(
      body: Stack(
        children: [
          if (camera != null && camera.value.isInitialized)
            Positioned.fill(child: CameraPreview(camera))
          else
            const Positioned.fill(child: ColoredBox(color: Colors.black87)),
          SafeArea(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_state) {
      case _LoadState.loading:
        return const Center(child: CircularProgressIndicator());
      case _LoadState.locationServiceDisabled:
        return _MessageWithRetry(
          message: 'Location services are off. Turn them on to find nearby spots.',
          onRetry: _load,
        );
      case _LoadState.needsPermission:
        return _MessageWithRetry(
          message: 'RUMOR needs location access to show nearby spots.',
          onRetry: _load,
        );
      case _LoadState.error:
        return _MessageWithRetry(
          message: 'Could not load nearby spots: $_errorMessage',
          onRetry: _load,
        );
      case _LoadState.ready:
        if (_nearby.isEmpty) {
          return const Center(
            child: Text(
              'No spots found nearby yet.',
              style: TextStyle(color: Colors.white),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _nearby.length,
          itemBuilder: (context, index) => _NearbyTile(item: _nearby[index]),
        );
    }
  }
}

class _NearbyBusiness {
  const _NearbyBusiness({required this.business, required this.distanceMeters});

  final Business business;
  final double distanceMeters;
}

class _MessageWithRetry extends StatelessWidget {
  const _MessageWithRetry({required this.message, required this.onRetry});

  final String message;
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
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _NearbyTile extends StatelessWidget {
  const _NearbyTile({required this.item});

  final _NearbyBusiness item;

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (item.business.badge) {
      BusinessBadge.green => Colors.green,
      BusinessBadge.yellow => Colors.yellow,
      BusinessBadge.red => Colors.red,
      BusinessBadge.notEnoughData => Colors.grey,
    };
    final distanceLabel = item.distanceMeters >= 1000
        ? '${(item.distanceMeters / 1000).toStringAsFixed(1)} km'
        : '${item.distanceMeters.round()} m';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: badgeColor, radius: 8),
        title: Text(item.business.name),
        subtitle: Text(item.business.address ?? ''),
        trailing: Text(distanceLabel),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GossipCardScreen(business: item.business),
          ),
        ),
      ),
    );
  }
}
