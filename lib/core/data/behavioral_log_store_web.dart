import 'dart:async';

class LogEntry {
  const LogEntry({
    required this.type,
    required this.confidence,
    required this.createdAt,
    this.snapshotPath,
  });

  final String type;
  final double confidence;
  final DateTime createdAt;
  final String? snapshotPath;
}

class BehavioralLogStore {
  BehavioralLogStore._();

  static final BehavioralLogStore instance = BehavioralLogStore._();

  final List<LogEntry> _logs = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Future<void> init() async {}

  Future<void> add({
    required String type,
    required double confidence,
    String? snapshotPath,
  }) async {
    _logs.insert(
      0,
      LogEntry(
        type: type,
        confidence: confidence,
        createdAt: DateTime.now(),
        snapshotPath: snapshotPath,
      ),
    );
    _changes.add(null);
  }

  Future<List<LogEntry>> recent({int limit = 20}) async {
    return _logs.take(limit).toList();
  }

  Future<int> anomalyCount() async {
    return _logs.length;
  }

  Future<double> averageConfidence() async {
    if (_logs.isEmpty) return 0;
    final total = _logs.fold<double>(0, (sum, log) => sum + log.confidence);
    return total / _logs.length;
  }

  Stream<void> watchLogs() async* {
    yield null;
    yield* _changes.stream;
  }
}
