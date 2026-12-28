import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/exercise_entity.dart';

class ExerciseModel extends ExerciseEntity {
  const ExerciseModel({
    required super.id,
    required super.familyId,
    required super.title,
    required super.description,
    super.videoUrl,
    required super.points,
    required super.createdAt,
    super.completions,
  });

  factory ExerciseModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedCreatedAt;
    final createdVal = map['createdAt'];
    if (createdVal is Timestamp) {
      parsedCreatedAt = createdVal.toDate();
    } else if (createdVal is String) {
      parsedCreatedAt = DateTime.tryParse(createdVal) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final completionsRaw = map['completions'] as Map<dynamic, dynamic>? ?? {};
    final completionsMap = completionsRaw.map((key, value) {
      final list = (value as List<dynamic>?)?.map((e) => e as String).toList() ?? <String>[];
      return MapEntry(key as String, list);
    });

    return ExerciseModel(
      id: id,
      familyId: map['familyId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      videoUrl: map['videoUrl'] as String?,
      points: (map['points'] as num? ?? 5).toInt(),
      createdAt: parsedCreatedAt,
      completions: completionsMap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'familyId': familyId,
      'title': title,
      'description': description,
      'videoUrl': videoUrl,
      'points': points,
      'createdAt': Timestamp.fromDate(createdAt),
      'completions': completions,
    };
  }

  Map<String, dynamic> toMockMap() {
    return {
      'familyId': familyId,
      'title': title,
      'description': description,
      'videoUrl': videoUrl,
      'points': points,
      'createdAt': createdAt.toIso8601String(),
      'completions': completions,
    };
  }

  factory ExerciseModel.fromEntity(ExerciseEntity entity) {
    return ExerciseModel(
      id: entity.id,
      familyId: entity.familyId,
      title: entity.title,
      description: entity.description,
      videoUrl: entity.videoUrl,
      points: entity.points,
      createdAt: entity.createdAt,
      completions: entity.completions,
    );
  }
}
