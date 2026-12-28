import '../../domain/entities/reward_entity.dart';
import '../../domain/entities/reward_request_entity.dart';
import '../../domain/repositories/rewards_repository.dart';
import '../datasources/rewards_service.dart';
import '../models/reward_model.dart';
import '../models/reward_request_model.dart';

class RewardsRepositoryImpl implements RewardsRepository {
  final RewardsService _rewardsService;

  RewardsRepositoryImpl(this._rewardsService);

  @override
  Future<void> createReward(RewardEntity reward) async {
    await _rewardsService.createReward(RewardModel.fromEntity(reward));
  }

  @override
  Future<void> updateReward(RewardEntity reward) async {
    await _rewardsService.updateReward(RewardModel.fromEntity(reward));
  }

  @override
  Future<void> deleteReward(String rewardId) async {
    await _rewardsService.deleteReward(rewardId);
  }

  @override
  Stream<List<RewardEntity>> streamRewards(String parentId) {
    return _rewardsService.streamRewards(parentId).map((list) => list.map((e) => e as RewardEntity).toList());
  }

  @override
  Future<void> requestReward(RewardRequestEntity request) async {
    await _rewardsService.requestReward(RewardRequestModel.fromEntity(request));
  }

  @override
  Stream<List<RewardRequestEntity>> streamRewardRequestsForParent(String parentId) {
    return _rewardsService.streamRewardRequestsForParent(parentId).map((list) => list.map((e) => e as RewardRequestEntity).toList());
  }

  @override
  Stream<List<RewardRequestEntity>> streamRewardRequestsForChild(String childId) {
    return _rewardsService.streamRewardRequestsForChild(childId).map((list) => list.map((e) => e as RewardRequestEntity).toList());
  }

  @override
  Future<void> approveRewardRequest(String requestId, String childId, int points) async {
    await _rewardsService.approveRewardRequest(requestId, childId, points);
  }

  @override
  Future<void> rejectRewardRequest(String requestId, String reason) async {
    await _rewardsService.rejectRewardRequest(requestId, reason);
  }

  @override
  Future<void> contributeToReward(String rewardId, String childId, String childName, int points) async {
    await _rewardsService.contributeToReward(rewardId, childId, childName, points);
  }
}
