import 'package:isar/isar.dart';

part 'behavioral_log.g.dart';

@collection
class BehavioralLog {
  Id id = Isar.autoIncrement;

  late String type; // 'Zero-G', 'Fall', 'Aggressive'

  late double confidence;

  String? snapshotPath;

  @Index()
  late DateTime createdAt;
}
