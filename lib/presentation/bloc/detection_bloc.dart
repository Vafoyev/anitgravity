import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/behavioral_log_store.dart';
import '../../core/engine/pose_detection_isolate.dart';

abstract class DetectionEvent extends Equatable {
  const DetectionEvent();

  @override
  List<Object?> get props => [];
}

class CameraEvent extends DetectionEvent {
  const CameraEvent.started();
}

class DetectionFrameProcessed extends DetectionEvent {
  const DetectionFrameProcessed(this.result);

  final PoseAnalysisResult result;

  @override
  List<Object?> get props => [result];
}

class FrameProcessed extends DetectionFrameProcessed {
  const FrameProcessed(super.result);
}

class AnomalyAlertEvent extends DetectionEvent {
  const AnomalyAlertEvent(this.type, this.confidence);

  final String type;
  final double confidence;

  @override
  List<Object?> get props => [type, confidence];
}

abstract class DetectionState extends Equatable {
  const DetectionState();

  @override
  List<Object?> get props => [];
}

class DetectionInitial extends DetectionState {}

class DetectionRunning extends DetectionState {
  const DetectionRunning({
    required this.lastResult,
    required this.motionDepth,
    required this.stability,
    required this.engineStatus,
  });

  final PoseAnalysisResult lastResult;
  final double motionDepth;
  final double stability;
  final String engineStatus;

  @override
  List<Object?> get props => [lastResult, motionDepth, stability, engineStatus];
}

class DetectionBloc extends Bloc<DetectionEvent, DetectionState> {
  DateTime? _lastLoggedAt;

  DetectionBloc() : super(DetectionInitial()) {
    on<CameraEvent>((event, emit) {
      emit(
        DetectionRunning(
          lastResult: PoseAnalysisResult.empty(),
          motionDepth: 0,
          stability: 1,
          engineStatus: 'Camera pipeline ready',
        ),
      );
    });
    on<DetectionFrameProcessed>((event, emit) async {
      final confidence = event.result.confidence.clamp(0.0, 1.0);
      final depth = (confidence * 0.72 + (event.result.isZeroG ? 0.22 : 0))
          .clamp(0.0, 1.0);
      final stability = (1 - confidence * 0.24).clamp(0.0, 1.0);

      emit(
        DetectionRunning(
          lastResult: event.result,
          motionDepth: depth,
          stability: stability,
          engineStatus: event.result.error == null
              ? 'Pose vector stream active'
              : 'Engine warning',
        ),
      );

      if (!event.result.isZeroG) return;
      add(AnomalyAlertEvent('Zero-G', event.result.confidence));
    });

    on<AnomalyAlertEvent>((event, emit) async {
      final current = state;
      if (current is DetectionRunning) {
        emit(
          DetectionRunning(
            lastResult: current.lastResult,
            motionDepth: current.motionDepth,
            stability: current.stability,
            engineStatus: '${event.type} alert registered',
          ),
        );
      }

      final now = DateTime.now();
      final last = _lastLoggedAt;
      if (last != null && now.difference(last).inSeconds < 5) return;

      _lastLoggedAt = now;
      await BehavioralLogStore.instance.add(
        type: event.type,
        confidence: event.confidence,
      );
    });
  }
}
