// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;
import 'dart:math';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/localization/app_localization.dart';
import '../../core/engine/pose_detection_isolate.dart';
import '../bloc/detection_bloc.dart';
import '../widgets/glass_panel.dart';

class LabScreen extends StatefulWidget {
  const LabScreen({super.key});

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  late final html.VideoElement _videoElement;
  late final String _viewType;
  html.MediaStream? _cameraStream;
  Timer? _timer;
  double _phase = 0;
  bool _cameraStarted = false;
  bool _useFrontCamera = true;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _viewType = 'anti-gravity-camera-${DateTime.now().microsecondsSinceEpoch}';
    _videoElement = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)'
      ..style.backgroundColor = '#000000';
    _videoElement.setAttribute('playsinline', 'true');
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _videoElement,
    );

    _timer = Timer.periodic(const Duration(milliseconds: 700), (_) {
      _phase += 0.45;
      final lift = (sin(_phase) + 1) / 2;
      final isZeroG = lift > 0.78;
      context.read<DetectionBloc>().add(
        FrameProcessed(
          PoseAnalysisResult(
            isZeroG: isZeroG,
            confidence: isZeroG ? 0.91 : 0.42 + lift * 0.2,
            timestamp: DateTime.now().millisecondsSinceEpoch,
          ),
        ),
      );
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final track
        in _cameraStream?.getTracks() ?? <html.MediaStreamTrack>[]) {
      track.stop();
    }
    super.dispose();
  }

  Future<void> _startCamera({bool? useFrontCamera}) async {
    try {
      final nextUseFront = useFrontCamera ?? _useFrontCamera;
      for (final track
          in _cameraStream?.getTracks() ?? <html.MediaStreamTrack>[]) {
        track.stop();
      }
      final stream = await html.window.navigator.mediaDevices?.getUserMedia({
        'video': {
          'facingMode': nextUseFront ? 'user' : 'environment',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        },
        'audio': false,
      });
      if (stream == null) {
        setState(() => _cameraError = context.tr('camera_not_found'));
        return;
      }

      _videoElement.srcObject = stream;
      await _videoElement.play();

      if (!mounted) return;
      setState(() {
        _cameraStream = stream;
        _cameraStarted = true;
        _useFrontCamera = nextUseFront;
        _cameraError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _cameraError = '${context.tr('camera_failed')}: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _WebLabBackground(
            phase: _phase,
            viewType: _viewType,
            cameraStarted: _cameraStarted,
            cameraError: _cameraError,
            cameraLabel: _useFrontCamera
                ? context.tr('front_camera')
                : context.tr('back_camera'),
            onStartCamera: () => _startCamera(),
            onSwitchCamera: _cameraStarted
                ? () => _startCamera(useFrontCamera: !_useFrontCamera)
                : null,
          ),
          BlocBuilder<DetectionBloc, DetectionState>(
            builder: (context, state) {
              final confidence = state is DetectionRunning
                  ? state.lastResult.confidence.clamp(0.0, 1.0)
                  : 0.0;
              final zeroG =
                  state is DetectionRunning && state.lastResult.isZeroG;
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('the_lab').toUpperCase(),
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              color: Colors.cyanAccent,
                              fontSize: 32,
                              letterSpacing: 2,
                            ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _Gauge(
                            label: context.tr('anomaly'),
                            value: confidence,
                          ),
                          _Gauge(
                            label: context.tr('stability').toUpperCase(),
                            value: 1 - confidence * 0.25,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _CameraModeChip(
                          label: _useFrontCamera
                              ? context.tr('front_camera')
                              : context.tr('back_camera'),
                          onSwitch: _cameraStarted
                              ? () => _startCamera(
                                  useFrontCamera: !_useFrontCamera,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _AnalyticsPanel(
                        motionDepth: state is DetectionRunning
                            ? state.motionDepth
                            : 0,
                        engineStatus: state is DetectionRunning
                            ? state.engineStatus
                            : context.tr('web_simulation'),
                      ),
                      const Spacer(),
                      AnimatedOpacity(
                        opacity: zeroG ? 1 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: const _AlertPill(),
                      ),
                      const SizedBox(height: 96),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WebLabBackground extends StatelessWidget {
  const _WebLabBackground({
    required this.phase,
    required this.viewType,
    required this.cameraStarted,
    required this.cameraLabel,
    required this.onStartCamera,
    this.cameraError,
    this.onSwitchCamera,
  });

  final double phase;
  final String viewType;
  final bool cameraStarted;
  final String cameraLabel;
  final String? cameraError;
  final VoidCallback onStartCamera;
  final VoidCallback? onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF03121C), Color(0xFF000000)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            opacity: cameraStarted ? 0.78 : 0,
            duration: const Duration(milliseconds: 350),
            child: HtmlElementView(viewType: viewType),
          ),
          if (cameraStarted)
            Positioned(
              left: 24,
              bottom: 112,
              child: _CameraModeChip(
                label: cameraLabel,
                onSwitch: onSwitchCamera,
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.16),
                  Colors.black.withValues(alpha: 0.46),
                ],
              ),
            ),
          ),
          CustomPaint(
            painter: _WebSkeletonPainter(phase, cameraStarted: cameraStarted),
            child: const SizedBox.expand(),
          ),
          if (!cameraStarted)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: GlassPanel(
                  borderRadius: 22,
                  glow: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_rounded,
                        color: Colors.cyanAccent,
                        size: 48,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.tr('camera_live'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        cameraError ?? context.tr('camera_overlay'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.68),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: onStartCamera,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(context.tr('start_camera')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CameraModeChip extends StatelessWidget {
  const _CameraModeChip({required this.label, this.onSwitch});

  final String label;
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      borderRadius: 18,
      glow: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_rounded,
            color: Colors.cyanAccent,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (onSwitch != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onSwitch,
              child: const Icon(
                Icons.cameraswitch_rounded,
                color: Colors.cyanAccent,
                size: 18,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WebSkeletonPainter extends CustomPainter {
  _WebSkeletonPainter(this.phase, {required this.cameraStarted});

  final double phase;
  final bool cameraStarted;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: cameraStarted ? 0.1 : 0.08)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final center = Offset(size.width / 2, size.height * 0.58 - sin(phase) * 22);
    final line = Paint()
      ..color = cameraStarted ? Colors.cyanAccent : Colors.cyanAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = Colors.indigoAccent;

    final joints = <Offset>[
      center + const Offset(0, -120),
      center + const Offset(-56, -72),
      center + const Offset(56, -72),
      center + Offset(-88, sin(phase) * 18),
      center + Offset(88, -sin(phase) * 18),
      center + const Offset(-36, 42),
      center + const Offset(36, 42),
      center + Offset(-64, 142 + cos(phase) * 18),
      center + Offset(64, 142 - cos(phase) * 18),
    ];

    void connect(int a, int b) => canvas.drawLine(joints[a], joints[b], line);
    connect(0, 1);
    connect(0, 2);
    connect(1, 3);
    connect(2, 4);
    connect(1, 5);
    connect(2, 6);
    connect(5, 6);
    connect(5, 7);
    connect(6, 8);

    for (final joint in joints) {
      canvas.drawCircle(joint, 7, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _WebSkeletonPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.cameraStarted != cameraStarted;
  }
}

class _AnalyticsPanel extends StatelessWidget {
  const _AnalyticsPanel({
    required this.motionDepth,
    required this.engineStatus,
  });

  final double motionDepth;
  final String engineStatus;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: GlassPanel(
        padding: const EdgeInsets.all(16),
        borderRadius: 18,
        glow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('engine_status').toUpperCase(),
              style: TextStyle(
                color: colors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricBar(
                    label: context.tr('motion_depth'),
                    value: motionDepth,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: _MetricBar(
                    label: context.tr('pose_tracking'),
                    value: 0.94,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              engineStatus,
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: 0.68),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colors.onSurface.withValues(alpha: 0.68),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: value.clamp(0.0, 1.0),
            color: colors.primary,
            backgroundColor: colors.onSurface.withValues(alpha: 0.12),
          ),
        ),
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 64,
          width: 64,
          child: CircularProgressIndicator(
            value: value,
            strokeWidth: 5,
            backgroundColor: Colors.white10,
            valueColor: const AlwaysStoppedAnimation(Colors.cyanAccent),
          ),
        ),
      ],
    );
  }
}

class _AlertPill extends StatelessWidget {
  const _AlertPill();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.22),
          border: Border.all(color: Colors.redAccent, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          context.tr('zero_g_detected'),
          style: const TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
