import '../../domain/entities/reward_entity.dart';

class RewardModel extends RewardEntity {
  const RewardModel({
    required super.id,
    required super.title,
    required super.description,
    required super.pointsRequired,
    required super.parentId,
    super.familyId,
    super.isShared = false,
    super.contributions = const {},
    super.iconKey,
  });

  factory RewardModel.fromMap(Map<String, dynamic> map, String id) {
    // Cast contributions safely
    final rawContributions = map['contributions'] as Map<dynamic, dynamic>? ?? {};
    final Map<String, int> contributionsMap = {};
    rawContributions.forEach((key, value) {
      contributionsMap[key.toString()] = (value as num? ?? 0).toInt();
    });

    return RewardModel(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      pointsRequired: (map['pointsRequired'] as num? ?? 0).toInt(),
      parentId: map['parentId'] as String? ?? '',
      familyId: map['familyId'] as String?,
      isShared: map['isShared'] as bool? ?? false,
      contributions: contributionsMap,
      iconKey: map['iconKey'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'pointsRequired': pointsRequired,
      'parentId': parentId,
      'familyId': familyId,
      'isShared': isShared,
      'contributions': contributions,
      'iconKey': iconKey,
    };
  }

  factory RewardModel.fromEntity(RewardEntity entity) {
    return RewardModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      pointsRequired: entity.pointsRequired,
      parentId: entity.parentId,
      familyId: entity.familyId,
      isShared: entity.isShared,
      contributions: entity.contributions,
      iconKey: entity.iconKey,
    );
  }
}
