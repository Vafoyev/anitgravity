import 'dart:isolate';

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PoseDetectionIsolate {
  static void spawn(SendPort sendPort) async {
    final receivePort = ReceivePort();
    sendPort.send(receivePort.sendPort);

    final poseDetector = PoseDetector(options: PoseDetectorOptions());

    await for (final message in receivePort) {
      if (message is PoseInputData) {
        try {
          final poses = await poseDetector.processImage(message.inputImage);
          final analysis = _analyzePoses(poses, message.timestamp);
          sendPort.send(analysis);
        } catch (e) {
          sendPort.send(PoseAnalysisResult.error(e.toString()));
        }
      } else if (message == 'close') {
        poseDetector.close();
        receivePort.close();
        break;
      }
    }
  }

  static PoseAnalysisResult _analyzePoses(List<Pose> poses, int timestamp) {
    if (poses.isEmpty) return PoseAnalysisResult.empty();

    // Logic for Anti-Gravity & Anomaly Detection
    final pose = poses.first;
    final hip = pose.landmarks[PoseLandmarkType.leftHip];
    final ankle = pose.landmarks[PoseLandmarkType.leftAnkle];

    if (hip == null || ankle == null) return PoseAnalysisResult.empty();

    // Heuristic: If hips and ankles are high and moving up/stable
    // This is a simplified version of the logic requested
    bool isZeroG = hip.y < 300 && ankle.y < 500; // Simplified coordinate check

    return PoseAnalysisResult(
      isZeroG: isZeroG,
      confidence: pose.landmarks.values.first.likelihood,
      timestamp: timestamp,
      poses: poses,
    );
  }
}

class PoseInputData {
  final InputImage inputImage;
  final int timestamp;
  PoseInputData(this.inputImage, this.timestamp);
}

class PoseAnalysisResult {
  final bool isZeroG;
  final double confidence;
  final int timestamp;
  final List<Pose>? poses;
  final String? error;

  PoseAnalysisResult({
    required this.isZeroG,
    required this.confidence,
    required this.timestamp,
    this.poses,
    this.error,
  });

  factory PoseAnalysisResult.empty() =>
      PoseAnalysisResult(isZeroG: false, confidence: 0, timestamp: 0);
  factory PoseAnalysisResult.error(String err) => PoseAnalysisResult(
    isZeroG: false,
    confidence: 0,
    timestamp: 0,
    error: err,
  );
}
