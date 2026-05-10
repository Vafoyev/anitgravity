import 'dart:async';

import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/behavioral_log.dart';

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

  Isar? _isar;

  Future<void> init() async {
    if (_isar != null) return;

    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open([BehavioralLogSchema], directory: dir.path);
  }

  Isar get database {
    final current = _isar;
    if (current == null) {
      throw StateError('BehavioralLogStore has not been initialized.');
    }
    return current;
  }

  Future<void> add({
    required String type,
    required double confidence,
    String? snapshotPath,
  }) async {
    final log = BehavioralLog()
      ..type = type
      ..confidence = confidence
      ..snapshotPath = snapshotPath
      ..createdAt = DateTime.now();

    await database.writeTxn(() async {
      await database.behavioralLogs.put(log);
    });
  }

  Future<List<LogEntry>> recent({int limit = 20}) async {
    final logs = await database.behavioralLogs
        .where()
        .sortByCreatedAtDesc()
        .limit(limit)
        .findAll();

    return logs
        .map(
          (log) => LogEntry(
            type: log.type,
            confidence: log.confidence,
            createdAt: log.createdAt,
            snapshotPath: log.snapshotPath,
          ),
        )
        .toList();
  }

  Future<int> anomalyCount() {
    return database.behavioralLogs.count();
  }

  Future<double> averageConfidence() async {
    final logs = await recent(limit: 50);
    if (logs.isEmpty) return 0;
    final total = logs.fold<double>(0, (sum, log) => sum + log.confidence);
    return total / logs.length;
  }

  Stream<void> watchLogs() {
    return database.behavioralLogs.watchLazy(fireImmediately: true);
  }
}
