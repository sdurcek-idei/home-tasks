import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/reward_entity.dart';
import '../../domain/entities/reward_request_entity.dart';
import '../../domain/repositories/rewards_repository.dart';

class RewardsProvider extends ChangeNotifier {
  final RewardsRepository _rewardsRepository;

  List<RewardEntity> _rewards = [];
  List<RewardRequestEntity> _requests = [];
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<RewardEntity>>? _rewardsSubscription;
  StreamSubscription<List<RewardRequestEntity>>? _requestsSubscription;

  List<RewardEntity> get rewards => _rewards;
  List<RewardRequestEntity> get requests => _requests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  RewardsProvider(this._rewardsRepository);

  void subscribeToRewards(String parentId) {
    _rewardsSubscription?.cancel();
    _rewardsSubscription = _rewardsRepository.streamRewards(parentId).listen((list) {
      _rewards = list;
      notifyListeners();
    });
  }

  void subscribeToRequestsForParent(String parentId) {
    _requestsSubscription?.cancel();
    _requestsSubscription = _rewardsRepository.streamRewardRequestsForParent(parentId).listen((list) {
      // Filter requests by parent's child list in the dashboard view, or get all requests
      _requests = list;
      _requests.sort((a, b) => b.requestedAt.compareTo(a.requestedAt)); // Newest first
      notifyListeners();
    });
  }

  void subscribeToRequestsForChild(String childId) {
    _requestsSubscription?.cancel();
    _requestsSubscription = _rewardsRepository.streamRewardRequestsForChild(childId).listen((list) {
      _requests = list;
      _requests.sort((a, b) => b.requestedAt.compareTo(a.requestedAt)); // Newest first
      notifyListeners();
    });
  }

  Future<void> createReward(String title, String description, int pointsRequired, String parentId, {bool isShared = false, String? familyId, String? iconKey}) async {
    _setLoading(true);
    _clearError();
    try {
      final reward = RewardEntity(
        id: 'reward_${const Uuid().v4()}',
        title: title,
        description: description,
        pointsRequired: pointsRequired,
        parentId: parentId,
        familyId: familyId ?? parentId,
        isShared: isShared,
        contributions: const {},
        iconKey: iconKey,
      );
      await _rewardsRepository.createReward(reward);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateReward(String rewardId, String title, String description, int pointsRequired, String parentId, {bool isShared = false, String? familyId, Map<String, int>? contributions, String? iconKey}) async {
    _setLoading(true);
    _clearError();
    try {
      final reward = RewardEntity(
        id: rewardId,
        title: title,
        description: description,
        pointsRequired: pointsRequired,
        parentId: parentId,
        familyId: familyId ?? parentId,
        isShared: isShared,
        contributions: contributions ?? const {},
        iconKey: iconKey,
      );
      await _rewardsRepository.updateReward(reward);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteReward(String rewardId) async {
    _setLoading(true);
    _clearError();
    try {
      await _rewardsRepository.deleteReward(rewardId);
      _rewards.removeWhere((r) => r.id == rewardId);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> requestReward(String rewardId, String rewardTitle, String childId, String childName, int points, {String? familyId}) async {
    _setLoading(true);
    _clearError();
    try {
      final request = RewardRequestEntity(
        id: 'req_${const Uuid().v4()}',
        rewardId: rewardId,
        rewardTitle: rewardTitle,
        childId: childId,
        childName: childName,
        points: points,
        status: 'pending',
        familyId: familyId,
        requestedAt: DateTime.now(),
      );
      await _rewardsRepository.requestReward(request);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> contributeToReward(String rewardId, String childId, String childName, int points) async {
    _setLoading(true);
    _clearError();
    try {
      await _rewardsRepository.contributeToReward(rewardId, childId, childName, points);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> approveRewardRequest(String requestId, String childId, int points) async {
    _setLoading(true);
    _clearError();
    try {
      await _rewardsRepository.approveRewardRequest(requestId, childId, points);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> rejectRewardRequest(String requestId, String reason) async {
    _setLoading(true);
    _clearError();
    try {
      await _rewardsRepository.rejectRewardRequest(requestId, reason);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _rewardsSubscription?.cancel();
    _requestsSubscription?.cancel();
    super.dispose();
  }
}
