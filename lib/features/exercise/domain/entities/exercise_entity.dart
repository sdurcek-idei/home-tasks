class ExerciseEntity {
  final String id;
  final String familyId;
  final String title;
  final String description;
  final String? videoUrl;
  final int points;
  final DateTime createdAt;
  final Map<String, List<String>> completions; // childId -> list of dates (YYYY-MM-DD)

  const ExerciseEntity({
    required this.id,
    required this.familyId,
    required this.title,
    required this.description,
    this.videoUrl,
    required this.points,
    required this.createdAt,
    this.completions = const {},
  });

  ExerciseEntity copyWith({
    String? id,
    String? familyId,
    String? title,
    String? description,
    String? videoUrl,
    int? points,
    DateTime? createdAt,
    Map<String, List<String>>? completions,
  }) {
    return ExerciseEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      title: title ?? this.title,
      description: description ?? this.description,
      videoUrl: videoUrl ?? this.videoUrl,
      points: points ?? this.points,
      createdAt: createdAt ?? this.createdAt,
      completions: completions ?? this.completions,
    );
  }
}
