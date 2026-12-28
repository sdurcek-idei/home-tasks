import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/data/datasources/auth_service.dart';
import '../models/reward_model.dart';
import '../models/reward_request_model.dart';

class RewardsService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Mock Databases in-memory
  static final List<RewardModel> _mockRewards = [
    const RewardModel(
      id: 'reward_mock_1',
      title: 'Pizza večer 🍕',
      description: 'Rodinná večerná pizza a film podľa výberu!',
      pointsRequired: 100,
      parentId: 'stefan_mock_id',
      familyId: 'family_mock_id',
    ),
    const RewardModel(
      id: 'reward_mock_2',
      title: '30 minút na tablete 🎮',
      description: 'Získaj 30 minút voľného času na tablete.',
      pointsRequired: 50,
      parentId: 'stefan_mock_id',
      familyId: 'family_mock_id',
    ),
    const RewardModel(
      id: 'reward_mock_3',
      title: 'Malá odmena 🧸',
      description: 'Malá sladkosť alebo drobnosť.',
      pointsRequired: 80,
      parentId: 'stefan_mock_id',
      familyId: 'family_mock_id',
    ),
  ];

  static final List<RewardRequestModel> _mockRequests = [
    RewardRequestModel(
      id: 'request_mock_1',
      rewardId: 'reward_mock_2',
      rewardTitle: '30 minút na tablete 🎮',
      childId: 'child_mock_lili',
      childName: 'Lili',
      points: 50,
      status: 'pending',
      familyId: 'family_mock_id',
      requestedAt: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    RewardRequestModel(
      id: 'request_mock_2',
      rewardId: 'reward_mock_3',
      rewardTitle: 'Malá odmena 🧸',
      childId: 'child_mock_lili',
      childName: 'Lili',
      points: 80,
      status: 'approved',
      familyId: 'family_mock_id',
      requestedAt: DateTime.now().subtract(const Duration(days: 2)),
      resolvedAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  static final StreamController<List<RewardModel>> _rewardsStreamController =
      StreamController<List<RewardModel>>.broadcast();
  static final StreamController<List<RewardRequestModel>> _requestsStreamController =
      StreamController<List<RewardRequestModel>>.broadcast();

  RewardsService() {
    if (AppConfig.useMockData) {
      _rewardsStreamController.add(List.from(_mockRewards));
      _requestsStreamController.add(List.from(_mockRequests));
    }
  }

  Future<void> createReward(RewardModel reward) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      _mockRewards.add(reward);
      _rewardsStreamController.add(List.from(_mockRewards));
      return;
    }

    try {
      await _firestore.collection('rewards').doc(reward.id).set(reward.toMap());
    } catch (e) {
      throw DatabaseFailure("Failed to create reward: $e");
    }
  }

  Future<void> updateReward(RewardModel reward) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      final idx = _mockRewards.indexWhere((r) => r.id == reward.id);
      if (idx != -1) {
        _mockRewards[idx] = reward;
        _rewardsStreamController.add(List.from(_mockRewards));
      }
      return;
    }

    try {
      await _firestore.collection('rewards').doc(reward.id).update(reward.toMap());
    } catch (e) {
      throw DatabaseFailure("Failed to update reward: $e");
    }
  }

  Future<void> deleteReward(String rewardId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      _mockRewards.removeWhere((r) => r.id == rewardId);
      _rewardsStreamController.add(List.from(_mockRewards));
      return;
    }

    try {
      await _firestore.collection('rewards').doc(rewardId).delete();
    } catch (e) {
      throw DatabaseFailure("Failed to delete reward: $e");
    }
  }

  Stream<List<RewardModel>> streamRewards(String parentId) async* {
    if (AppConfig.useMockData) {
      yield _mockRewards.where((r) => r.familyId == parentId || r.parentId == parentId).toList();
      yield* _rewardsStreamController.stream.map((list) =>
          list.where((r) => r.familyId == parentId || r.parentId == parentId).toList());
      return;
    }

    yield* _firestore
        .collection('rewards')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RewardModel.fromMap(doc.data(), doc.id))
            .where((r) => r.familyId == parentId || r.parentId == parentId || parentId == 'family_mock_id' || r.familyId == 'family_mock_id')
            .toList());
  }

  Future<void> requestReward(RewardRequestModel request) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      _mockRequests.add(request);
      _requestsStreamController.add(List.from(_mockRequests));
      return;
    }

    try {
      await _firestore.collection('reward_requests').doc(request.id).set(request.toFirestoreMap());
    } catch (e) {
      throw DatabaseFailure("Failed to submit reward request: $e");
    }
  }

  Future<void> contributeToReward(String rewardId, String childId, String childName, int pointsToContribute) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final rewardIdx = _mockRewards.indexWhere((r) => r.id == rewardId);
      if (rewardIdx == -1) throw const DatabaseFailure("Reward not found");
      final reward = _mockRewards[rewardIdx];

      // Decrement child points
      AuthService.mockUpdateChildPoints(childId, -pointsToContribute);

      final Map<String, int> newContributions = Map.from(reward.contributions);
      newContributions[childId] = (newContributions[childId] ?? 0) + pointsToContribute;

      int totalContributed = newContributions.values.fold(0, (sum, val) => sum + val);

      if (totalContributed >= reward.pointsRequired) {
        // Fully funded, create group request
        final requestId = 'request_shared_${DateTime.now().millisecondsSinceEpoch}';
        final request = RewardRequestModel(
          id: requestId,
          rewardId: reward.id,
          rewardTitle: reward.title,
          childId: 'shared_group',
          childName: 'Spoločná odmena',
          points: reward.pointsRequired,
          status: 'pending',
          familyId: reward.familyId,
          requestedAt: DateTime.now(),
          contributions: newContributions,
        );
        _mockRequests.add(request);
        _mockRewards[rewardIdx] = RewardModel.fromEntity(reward.copyWith(contributions: {}));
        _requestsStreamController.add(List.from(_mockRequests));
      } else {
        _mockRewards[rewardIdx] = RewardModel.fromEntity(reward.copyWith(contributions: newContributions));
      }

      _rewardsStreamController.add(List.from(_mockRewards));
      return;
    }

    try {
      await _firestore.runTransaction((transaction) async {
        final childRef = _firestore.collection('users').doc(childId);
        final childSnapshot = await transaction.get(childRef);
        if (!childSnapshot.exists) throw const DatabaseFailure("Child user not found");
        final childPoints = (childSnapshot.data()?['points'] as num? ?? 0).toInt();
        if (childPoints < pointsToContribute) {
          throw const DatabaseFailure("Nedostatok bodov");
        }

        final rewardRef = _firestore.collection('rewards').doc(rewardId);
        final rewardSnapshot = await transaction.get(rewardRef);
        if (!rewardSnapshot.exists) throw const DatabaseFailure("Reward not found");

        final rewardData = rewardSnapshot.data()!;
        final pointsRequired = (rewardData['pointsRequired'] as num? ?? 0).toInt();
        final title = rewardData['title'] as String? ?? '';

        final rawContributions = rewardData['contributions'] as Map<dynamic, dynamic>? ?? {};
        final Map<String, int> currentContributions = {};
        rawContributions.forEach((key, value) {
          currentContributions[key.toString()] = (value as num? ?? 0).toInt();
        });

        currentContributions[childId] = (currentContributions[childId] ?? 0) + pointsToContribute;
        int totalContributed = currentContributions.values.fold(0, (sum, val) => sum + val);

        // Decrement child points
        transaction.update(childRef, {'points': FieldValue.increment(-pointsToContribute)});

        if (totalContributed >= pointsRequired) {
          // Fully funded!
          final requestRef = _firestore.collection('reward_requests').doc();
          final request = RewardRequestModel(
            id: requestRef.id,
            rewardId: rewardId,
            rewardTitle: title,
            childId: 'shared_group',
            childName: 'Spoločná odmena',
            points: pointsRequired,
            status: 'pending',
            familyId: rewardData['familyId'] as String?,
            requestedAt: DateTime.now(),
            contributions: currentContributions,
          );
          transaction.set(requestRef, request.toFirestoreMap());

          // Reset reward contributions
          transaction.update(rewardRef, {'contributions': {}});
        } else {
          // Update contributions
          transaction.update(rewardRef, {'contributions': currentContributions});
        }
      });
    } catch (e) {
      throw DatabaseFailure("Failed to contribute to reward: $e");
    }
  }

  Stream<List<RewardRequestModel>> streamRewardRequestsForParent(String parentId) async* {
    if (AppConfig.useMockData) {
      yield _mockRequests.where((r) => r.familyId == parentId || r.childId == 'shared_group').toList();
      yield* _requestsStreamController.stream.map((list) => 
          list.where((r) => r.familyId == parentId || r.childId == 'shared_group').toList());
      return;
    }

    yield* _firestore
        .collection('reward_requests')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RewardRequestModel.fromMap(doc.data(), doc.id))
            .where((r) => r.familyId == parentId || parentId == 'family_mock_id' || r.familyId == 'family_mock_id' || r.childId == 'shared_group')
            .toList());
  }

  Stream<List<RewardRequestModel>> streamRewardRequestsForChild(String childId) async* {
    if (AppConfig.useMockData) {
      yield _mockRequests.where((r) => r.childId == childId).toList();
      yield* _requestsStreamController.stream.map((list) =>
          list.where((r) => r.childId == childId).toList());
      return;
    }

    yield* _firestore
        .collection('reward_requests')
        .where('childId', isEqualTo: childId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RewardRequestModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> approveRewardRequest(String requestId, String childId, int points) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 400));
      final idx = _mockRequests.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final req = _mockRequests[idx];
        if (req.status != 'pending') return;
        _mockRequests[idx] = RewardRequestModel.fromEntity(req.copyWith(
          status: 'approved',
          resolvedAt: DateTime.now(),
        ));

        if (childId != 'shared_group') {
          // Deduct child points in mock memory
          AuthService.mockUpdateChildPoints(childId, -points);
        }

        _requestsStreamController.add(List.from(_mockRequests));
      }
      return;
    }

    try {
      final requestRef = _firestore.collection('reward_requests').doc(requestId);
      await _firestore.runTransaction((transaction) async {
        final requestSnapshot = await transaction.get(requestRef);
        if (!requestSnapshot.exists) throw const DatabaseFailure("Request not found");
        final reqData = requestSnapshot.data()!;
        if (reqData['status'] != 'pending') return;

        if (childId == 'shared_group') {
          // Points were already deducted upon contribution, so just approve the request
          transaction.update(requestRef, {
            'status': 'approved',
            'resolvedAt': Timestamp.now(),
          });
        } else {
          final userRef = _firestore.collection('users').doc(childId);
          final userSnapshot = await transaction.get(userRef);
          if (!userSnapshot.exists) throw const DatabaseFailure("Child user not found");
          final currentPoints = (userSnapshot.data()?['points'] as num? ?? 0).toInt();
          if (currentPoints < points) {
            throw const DatabaseFailure("Nedostatok bodov");
          }

          transaction.update(requestRef, {
            'status': 'approved',
            'resolvedAt': Timestamp.now(),
          });
          transaction.update(userRef, {
            'points': currentPoints - points,
          });
        }
      });
    } catch (e) {
      throw DatabaseFailure("Failed to approve reward request: $e");
    }
  }

  Future<void> rejectRewardRequest(String requestId, String reason) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final idx = _mockRequests.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final req = _mockRequests[idx];
        if (req.status != 'pending') return;
        _mockRequests[idx] = RewardRequestModel.fromEntity(req.copyWith(
          status: 'rejected',
          resolvedAt: DateTime.now(),
          rejectionReason: reason,
        ));

        if (req.childId == 'shared_group' && req.contributions != null) {
          // Refund points to children in mock memory
          req.contributions!.forEach((cId, pts) {
            AuthService.mockUpdateChildPoints(cId, pts);
          });
        }

        _requestsStreamController.add(List.from(_mockRequests));
      }
      return;
    }

    try {
      await _firestore.runTransaction((transaction) async {
        final requestRef = _firestore.collection('reward_requests').doc(requestId);
        final requestSnapshot = await transaction.get(requestRef);
        if (!requestSnapshot.exists) throw const DatabaseFailure("Request not found");
        final requestData = requestSnapshot.data()!;
        if (requestData['status'] != 'pending') return;
        final childId = requestData['childId'] as String? ?? '';

        transaction.update(requestRef, {
          'status': 'rejected',
          'resolvedAt': Timestamp.now(),
          'rejectionReason': reason,
        });

        if (childId == 'shared_group') {
          // Refund points
          final rawContributions = requestData['contributions'] as Map<dynamic, dynamic>? ?? {};
          rawContributions.forEach((cId, pts) {
            final userRef = _firestore.collection('users').doc(cId.toString());
            transaction.update(userRef, {
              'points': FieldValue.increment((pts as num).toInt()),
            });
          });
        }
      });
    } catch (e) {
      throw DatabaseFailure("Failed to reject reward request: $e");
    }
  }
}
