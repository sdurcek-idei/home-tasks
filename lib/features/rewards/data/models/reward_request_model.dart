import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/reward_request_entity.dart';

class RewardRequestModel extends RewardRequestEntity {
  const RewardRequestModel({
    required super.id,
    required super.rewardId,
    required super.rewardTitle,
    required super.childId,
    required super.childName,
    required super.points,
    required super.status,
    super.familyId,
    required super.requestedAt,
    super.resolvedAt,
    super.rejectionReason,
    super.contributions,
  });

  factory RewardRequestModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    final rawContributions = map['contributions'] as Map<dynamic, dynamic>? ?? {};
    final Map<String, int> contributionsMap = {};
    rawContributions.forEach((key, value) {
      contributionsMap[key.toString()] = (value as num? ?? 0).toInt();
    });

    return RewardRequestModel(
      id: id,
      rewardId: map['rewardId'] as String? ?? '',
      rewardTitle: map['rewardTitle'] as String? ?? '',
      childId: map['childId'] as String? ?? '',
      childName: map['childName'] as String? ?? '',
      points: (map['points'] as num? ?? 0).toInt(),
      status: map['status'] as String? ?? 'pending',
      familyId: map['familyId'] as String?,
      requestedAt: parseDate(map['requestedAt']),
      resolvedAt: map['resolvedAt'] != null ? parseDate(map['resolvedAt']) : null,
      rejectionReason: map['rejectionReason'] as String?,
      contributions: contributionsMap.isEmpty ? null : contributionsMap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rewardId': rewardId,
      'rewardTitle': rewardTitle,
      'childId': childId,
      'childName': childName,
      'points': points,
      'status': status,
      'familyId': familyId,
      'requestedAt': requestedAt.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
      'rejectionReason': rejectionReason,
      'contributions': contributions,
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'rewardId': rewardId,
      'rewardTitle': rewardTitle,
      'childId': childId,
      'childName': childName,
      'points': points,
      'status': status,
      'familyId': familyId,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'rejectionReason': rejectionReason,
      'contributions': contributions,
    };
  }

  factory RewardRequestModel.fromEntity(RewardRequestEntity entity) {
    return RewardRequestModel(
      id: entity.id,
      rewardId: entity.rewardId,
      rewardTitle: entity.rewardTitle,
      childId: entity.childId,
      childName: entity.childName,
      points: entity.points,
      status: entity.status,
      familyId: entity.familyId,
      requestedAt: entity.requestedAt,
      resolvedAt: entity.resolvedAt,
      rejectionReason: entity.rejectionReason,
      contributions: entity.contributions,
    );
  }
}
