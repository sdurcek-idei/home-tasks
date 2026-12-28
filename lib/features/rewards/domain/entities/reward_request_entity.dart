class RewardRequestEntity {
  final String id;
  final String rewardId;
  final String rewardTitle;
  final String childId;
  final String childName;
  final int points;
  final String status; // 'pending', 'approved', 'rejected'
  final String? familyId;
  final DateTime requestedAt;
  final DateTime? resolvedAt;
  final String? rejectionReason;
  final Map<String, int>? contributions; // childId -> points contributed (for refunds)

  const RewardRequestEntity({
    required this.id,
    required this.rewardId,
    required this.rewardTitle,
    required this.childId,
    required this.childName,
    required this.points,
    required this.status,
    this.familyId,
    required this.requestedAt,
    this.resolvedAt,
    this.rejectionReason,
    this.contributions,
  });

  RewardRequestEntity copyWith({
    String? id,
    String? rewardId,
    String? rewardTitle,
    String? childId,
    String? childName,
    int? points,
    String? status,
    String? familyId,
    DateTime? requestedAt,
    DateTime? resolvedAt,
    String? rejectionReason,
    Map<String, int>? contributions,
  }) {
    return RewardRequestEntity(
      id: id ?? this.id,
      rewardId: rewardId ?? this.rewardId,
      rewardTitle: rewardTitle ?? this.rewardTitle,
      childId: childId ?? this.childId,
      childName: childName ?? this.childName,
      points: points ?? this.points,
      status: status ?? this.status,
      familyId: familyId ?? this.familyId,
      requestedAt: requestedAt ?? this.requestedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      contributions: contributions ?? this.contributions,
    );
  }
}
