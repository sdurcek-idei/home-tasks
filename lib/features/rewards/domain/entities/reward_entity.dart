class RewardEntity {
  final String id;
  final String title;
  final String description;
  final int pointsRequired;
  final String parentId;
  final String? familyId;
  final bool isShared;
  final Map<String, int> contributions; // childId -> points
  final String? iconKey;

  const RewardEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.pointsRequired,
    required this.parentId,
    this.familyId,
    this.isShared = false,
    this.contributions = const {},
    this.iconKey,
  });

  RewardEntity copyWith({
    String? id,
    String? title,
    String? description,
    int? pointsRequired,
    String? parentId,
    String? familyId,
    bool? isShared,
    Map<String, int>? contributions,
    String? iconKey,
  }) {
    return RewardEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      pointsRequired: pointsRequired ?? this.pointsRequired,
      parentId: parentId ?? this.parentId,
      familyId: familyId ?? this.familyId,
      isShared: isShared ?? this.isShared,
      contributions: contributions ?? this.contributions,
      iconKey: iconKey ?? this.iconKey,
    );
  }
}
