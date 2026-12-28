import '../../domain/entities/reward_entity.dart';
import '../../domain/entities/reward_request_entity.dart';

abstract class RewardsRepository {
  Future<void> createReward(RewardEntity reward);
  Future<void> updateReward(RewardEntity reward);
  Future<void> deleteReward(String rewardId);
  Stream<List<RewardEntity>> streamRewards(String parentId);
  Future<void> requestReward(RewardRequestEntity request);
  Stream<List<RewardRequestEntity>> streamRewardRequestsForParent(String parentId);
  Stream<List<RewardRequestEntity>> streamRewardRequestsForChild(String childId);
  Future<void> approveRewardRequest(String requestId, String childId, int points);
  Future<void> rejectRewardRequest(String requestId, String reason);
  Future<void> contributeToReward(String rewardId, String childId, String childName, int points);
}
