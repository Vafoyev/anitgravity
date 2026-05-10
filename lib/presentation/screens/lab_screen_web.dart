import 'dart:async';
import 'dart:math';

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
  Timer? _timer;
  double _phase = 0;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _WebLabBackground(phase: _phase),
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
  const _WebLabBackground({required this.phase});

  final double phase;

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
      child: CustomPaint(
        painter: _WebSkeletonPainter(phase),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _WebSkeletonPainter extends CustomPainter {
  _WebSkeletonPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final center = Offset(
      size.width / 2,
      size.height / 2 + 20 - sin(phase) * 26,
    );
    final line = Paint()
      ..color = Colors.cyanAccent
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
    return oldDelegate.phase != phase;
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
