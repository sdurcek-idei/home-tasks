import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/app_config.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/data/datasources/auth_service.dart';
import '../../data/models/creeper_quest_model.dart';

class CreeperProvider with ChangeNotifier {
  List<CreeperQuestModel> _quests = [];
  bool _isLoading = false;
  String? _error;

  static final List<CreeperQuestModel> _mockQuests = [];

  List<CreeperQuestModel> get quests => _quests;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadQuestsForParent(String familyId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        await Future.delayed(const Duration(milliseconds: 250));
        _quests = List.from(_mockQuests)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else {
        final snapshot = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('creeper_quests')
            .orderBy('createdAt', descending: true)
            .get();

        _quests = snapshot.docs
            .map((doc) => CreeperQuestModel.fromMap(doc.data(), doc.id))
            .toList();
      }
    } catch (e) {
      _error = 'Chyba načítania Creeper výziev: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadQuestsForChild(String familyId, String childId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      List<CreeperQuestModel> loaded = [];
      if (AppConfig.useMockData) {
        await Future.delayed(const Duration(milliseconds: 250));
        loaded = _mockQuests
            .where((q) => q.childId == childId || q.childId == 'all')
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else {
        final snapshot = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('creeper_quests')
            .orderBy('createdAt', descending: true)
            .get();

        loaded = snapshot.docs
            .map((doc) => CreeperQuestModel.fromMap(doc.data(), doc.id))
            .where((q) => q.childId == childId || q.childId == 'all')
            .toList();
      }

      _quests = loaded;
    } catch (e) {
      _error = 'Chyba načítania Creeper výziev: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createQuest(CreeperQuestModel quest) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        final newQuest = quest.copyWith(
          id: quest.id.isEmpty ? 'creeper_${DateTime.now().millisecondsSinceEpoch}' : quest.id,
        );
        _mockQuests.insert(0, newQuest);
        _quests = List.from(_mockQuests);
      } else {
        final colRef = FirebaseFirestore.instance
            .collection('families')
            .doc(quest.familyId)
            .collection('creeper_quests');
        final docRef = quest.id.isEmpty ? colRef.doc() : colRef.doc(quest.id);
        final saved = quest.copyWith(id: docRef.id);
        await docRef.set(saved.toMap());
        _quests.insert(0, saved);
      }
    } catch (e) {
      _error = 'Chyba vytvárania Creeper výzvy: $e';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteQuest(String familyId, String questId) async {
    try {
      if (AppConfig.useMockData) {
        _mockQuests.removeWhere((q) => q.id == questId);
        _quests.removeWhere((q) => q.id == questId);
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('creeper_quests')
            .doc(questId)
            .delete();
        _quests.removeWhere((q) => q.id == questId);
      }
      notifyListeners();
    } catch (e) {
      _error = 'Chyba mazania Creeper výzvy: $e';
      notifyListeners();
    }
  }

  /// Records a Creeper game win or explosion, atomically updating child points.
  /// Returns the actual points delta (+rewardPoints, -penaltyPoints, or 0 if already completed replay).
  Future<int> recordQuestResult({
    required String familyId,
    required String childId,
    required CreeperQuestModel quest,
    required bool won,
    required int totalMistakes,
    required AuthProvider authProvider,
  }) async {
    int appliedDelta = 0;

    try {
      if (quest.isDefaultPractice) {
        // Practice quest: award/deduct points directly via transaction
        final delta = won ? quest.rewardPoints : -quest.penaltyPoints;
        appliedDelta = delta;

        if (AppConfig.useMockData) {
          AuthService.mockUpdateChildPoints(childId, delta);
        } else {
          final userRef = FirebaseFirestore.instance.collection('users').doc(childId);
          await FirebaseFirestore.instance.runTransaction((transaction) async {
            final userDoc = await transaction.get(userRef);
            if (!userDoc.exists) return;
            final currentPts = (userDoc.data()?['points'] as num? ?? 0).toInt();
            final nextPts = (currentPts + delta) < 0 ? 0 : (currentPts + delta);
            transaction.update(userRef, {'points': nextPts});
          });
        }
        await authProvider.reloadCurrentUser();
        return appliedDelta;
      }

      if (AppConfig.useMockData) {
        final idx = _mockQuests.indexWhere((q) => q.id == quest.id);
        if (idx != -1) {
          final current = _mockQuests[idx];
          final wasAlreadyCompleted = current.status == 'completed';
          final nextBest = (current.bestMistakes == null || totalMistakes < current.bestMistakes!)
              ? totalMistakes
              : current.bestMistakes;

          if (won && !wasAlreadyCompleted) {
            appliedDelta = current.rewardPoints;
            AuthService.mockUpdateChildPoints(childId, appliedDelta);
          } else if (!won && !wasAlreadyCompleted) {
            appliedDelta = -current.penaltyPoints;
            AuthService.mockUpdateChildPoints(childId, appliedDelta);
          }

          _mockQuests[idx] = current.copyWith(
            status: won ? 'completed' : current.status,
            attempts: current.attempts + 1,
            bestMistakes: won ? nextBest : current.bestMistakes,
            completedAt: won ? DateTime.now() : current.completedAt,
          );
          _quests = _mockQuests
              .where((q) => q.childId == childId || q.childId == 'all')
              .toList();
          notifyListeners();
        }
      } else {
        final questRef = FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('creeper_quests')
            .doc(quest.id);
        final userRef = FirebaseFirestore.instance.collection('users').doc(childId);

        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final qSnap = await transaction.get(questRef);
          if (!qSnap.exists) return;
          final qData = qSnap.data()!;
          final wasAlreadyCompleted = (qData['status'] as String? ?? 'pending') == 'completed';
          final currentAttempts = (qData['attempts'] as num? ?? 0).toInt();
          final currentBest = (qData['bestMistakes'] as num?)?.toInt();

          final uSnap = await transaction.get(userRef);

          final updates = <String, dynamic>{
            'attempts': currentAttempts + 1,
          };

          if (won) {
            updates['status'] = 'completed';
            if (!wasAlreadyCompleted) {
              updates['completedAt'] = Timestamp.now();
            }
            if (currentBest == null || totalMistakes < currentBest) {
              updates['bestMistakes'] = totalMistakes;
            }
          }

          transaction.update(questRef, updates);

          if (!wasAlreadyCompleted && uSnap.exists) {
            final currentPts = (uSnap.data()?['points'] as num? ?? 0).toInt();
            final delta = won ? quest.rewardPoints : -quest.penaltyPoints;
            final nextPts = (currentPts + delta) < 0 ? 0 : (currentPts + delta);
            transaction.update(userRef, {'points': nextPts});
            appliedDelta = delta;
          }
        });

        await loadQuestsForChild(familyId, childId);
      }

      await authProvider.reloadCurrentUser();
    } catch (e) {
      debugPrint('Failed to record Creeper quest result: $e');
    }

    return appliedDelta;
  }
}
