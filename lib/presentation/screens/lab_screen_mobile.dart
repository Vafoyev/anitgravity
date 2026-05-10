import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../core/localization/app_localization.dart';
import '../../core/engine/pose_detection_isolate.dart';
import '../bloc/detection_bloc.dart';
import '../widgets/glass_panel.dart';
import '../widgets/skeleton_painter.dart';

class LabScreen extends StatefulWidget {
  const LabScreen({super.key});

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  CameraController? _cameraController;
  late final PoseDetector _poseDetector;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  bool _isProcessing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _poseDetector = PoseDetector(options: PoseDetectorOptions());
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = context.tr('camera_not_found'));
        return;
      }

      final backIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
      _cameraIndex = backIndex == -1 ? 0 : backIndex;
      await _startSelectedCamera();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '${context.tr('camera_failed')}: $error');
    }
  }

  Future<void> _startSelectedCamera() async {
    final oldController = _cameraController;
    if (oldController != null) {
      await oldController.stopImageStream();
      await oldController.dispose();
    }

    final controller = CameraController(
      _cameras[_cameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await controller.initialize();
    await controller.startImageStream(_processCameraImage);

    if (!mounted) return;
    setState(() {
      _cameraController = controller;
      _error = null;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    HapticFeedback.selectionClick();
    setState(() {
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
      _cameraController = null;
    });
    await _startSelectedCamera();
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing || !mounted) return;
    _isProcessing = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }

      final poses = await _poseDetector.processImage(inputImage);
      if (!mounted) return;

      context.read<DetectionBloc>().add(
        FrameProcessed(
          _analyzePoses(poses, DateTime.now().millisecondsSinceEpoch),
        ),
      );
    } catch (error) {
      if (mounted) {
        context.read<DetectionBloc>().add(
          FrameProcessed(PoseAnalysisResult.error(error.toString())),
        );
      }
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final controller = _cameraController;
    if (controller == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(
      controller.description.sensorOrientation,
    );
    final format = InputImageFormatValue.fromRawValue(image.format.raw);

    if (rotation == null || format == null) return null;

    final allBytes = WriteBuffer();
    for (final plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  PoseAnalysisResult _analyzePoses(List<Pose> poses, int timestamp) {
    if (poses.isEmpty) return PoseAnalysisResult.empty();

    final pose = poses.first;
    final hip = pose.landmarks[PoseLandmarkType.leftHip];
    final ankle = pose.landmarks[PoseLandmarkType.leftAnkle];
    if (hip == null || ankle == null) return PoseAnalysisResult.empty();

    final isZeroG = hip.y < 300 && ankle.y < 500;

    return PoseAnalysisResult(
      isZeroG: isZeroG,
      confidence: pose.landmarks.values.first.likelihood,
      timestamp: timestamp,
      poses: poses,
    );
  }

  @override
  void dispose() {
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.cyanAccent),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(controller),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.08),
                  Colors.black.withValues(alpha: 0.42),
                ],
              ),
            ),
          ),
          BlocBuilder<DetectionBloc, DetectionState>(
            builder: (context, state) {
              if (state is DetectionRunning) {
                return CustomPaint(
                  painter: SkeletonPainter(
                    state.lastResult.poses ?? [],
                    controller.value.previewSize ?? const Size(480, 640),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          _LabOverlay(
            cameraLabel:
                controller.description.lensDirection ==
                    CameraLensDirection.front
                ? context.tr('front_camera')
                : context.tr('back_camera'),
            onSwitchCamera: _cameras.length > 1 ? _switchCamera : null,
          ),
        ],
      ),
    );
  }
}

class _LabOverlay extends StatelessWidget {
  const _LabOverlay({required this.cameraLabel, this.onSwitchCamera});

  final String cameraLabel;
  final VoidCallback? onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            BlocBuilder<DetectionBloc, DetectionState>(
              builder: (context, state) {
                final confidence = state is DetectionRunning
                    ? state.lastResult.confidence.clamp(0.0, 1.0)
                    : 0.0;
                final stability = 1 - confidence * 0.2;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Gauge(label: 'ANOMALY', value: confidence),
                    _Gauge(label: 'STABILITY', value: stability),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: GlassPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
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
                      cameraLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    if (onSwitchCamera != null) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onSwitchCamera,
                        child: const Icon(
                          Icons.cameraswitch_rounded,
                          color: Colors.cyanAccent,
                          size: 18,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            BlocBuilder<DetectionBloc, DetectionState>(
              builder: (context, state) {
                return GlassPanel(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 18,
                  glow: true,
                  child: Row(
                    children: [
                      Expanded(
                        child: _MetricBar(
                          label: context.tr('motion_depth'),
                          value: state is DetectionRunning
                              ? state.motionDepth
                              : 0,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _MetricBar(
                          label: context.tr('pose_tracking'),
                          value: state is DetectionRunning ? 0.94 : 0,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const Spacer(),
            BlocBuilder<DetectionBloc, DetectionState>(
              builder: (context, state) {
                final isZeroG =
                    state is DetectionRunning && state.lastResult.isZeroG;
                return AnimatedOpacity(
                  opacity: isZeroG ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: const _AlertPill(),
                );
              },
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: value.clamp(0.0, 1.0),
            color: Colors.cyanAccent,
            backgroundColor: Colors.white12,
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
          height: 60,
          width: 60,
          child: CircularProgressIndicator(
            value: value,
            strokeWidth: 4,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.2),
        border: Border.all(color: Colors.redAccent, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'ZERO-G DETECTED',
        style: TextStyle(
          color: Colors.redAccent,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }
}
