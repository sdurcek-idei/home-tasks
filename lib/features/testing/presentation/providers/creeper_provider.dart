import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/app_config.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/creeper_quest_model.dart';
import '../../data/services/learning_progress_service.dart';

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

  /// Records a Creeper game win or explosion with High-Water Mark top-up points:
  /// - Win: proportional score based on mistakes (0 mistakes = 100%, more mistakes = partial).
  ///   Child earns ONLY the missing top-up points above their previous best.
  /// - Once max rewardPoints is earned, all future replays are FREE PRACTICE with NO penalty!
  Future<LearningAttemptResult> recordQuestResult({
    required String familyId,
    required String childId,
    required CreeperQuestModel quest,
    required bool won,
    required int totalMistakes,
    required AuthProvider authProvider,
  }) async {
    final safeMaxMistakes = quest.maxMistakes > 0 ? quest.maxMistakes : 10;
    final int attemptPoints = won
        ? (((safeMaxMistakes - totalMistakes).clamp(1, safeMaxMistakes) / safeMaxMistakes) *
                quest.rewardPoints)
            .round()
            .clamp(1, quest.rewardPoints)
        : 0;

    final result = await LearningProgressService.recordAttempt(
      familyId: familyId,
      childId: childId,
      moduleId: 'creeper_${quest.id}',
      moduleType: 'creeper',
      attemptPoints: attemptPoints,
      maxPoints: quest.rewardPoints,
      failed: !won,
      penaltyPoints: quest.penaltyPoints,
      authProvider: authProvider,
    );

    // Update quest metadata (attempts, bestMistakes, status) for custom quests
    if (!quest.isDefaultPractice) {
      try {
        if (AppConfig.useMockData) {
          final idx = _mockQuests.indexWhere((q) => q.id == quest.id);
          if (idx != -1) {
            final current = _mockQuests[idx];
            final nextBest = (current.bestMistakes == null || totalMistakes < current.bestMistakes!)
                ? totalMistakes
                : current.bestMistakes;
            _mockQuests[idx] = current.copyWith(
              status: result.isNowMaxed ? 'completed' : current.status,
              attempts: current.attempts + 1,
              bestMistakes: won ? nextBest : current.bestMistakes,
              completedAt: result.isNowMaxed ? DateTime.now() : current.completedAt,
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
          final updates = <String, dynamic>{
            'attempts': FieldValue.increment(1),
          };
          if (result.isNowMaxed) {
            updates['status'] = 'completed';
            updates['completedAt'] = Timestamp.now();
          }
          if (won && (quest.bestMistakes == null || totalMistakes < quest.bestMistakes!)) {
            updates['bestMistakes'] = totalMistakes;
          }
          await questRef.update(updates);
          await loadQuestsForChild(familyId, childId);
        }
      } catch (e) {
        debugPrint('Failed to update Creeper quest metadata: $e');
      }
    }

    return result;
  }

  /// Parent resets a Creeper quest's earned points back to 0 so kids can earn points again.
  Future<void> resetQuestProgress(String familyId, CreeperQuestModel quest) async {
    await LearningProgressService.resetModuleProgress(
      familyId: familyId,
      moduleId: 'creeper_${quest.id}',
    );
    if (!quest.isDefaultPractice && !AppConfig.useMockData) {
      try {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('creeper_quests')
            .doc(quest.id)
            .update({'status': 'pending'});
        await loadQuestsForParent(familyId);
      } catch (e) {
        debugPrint('Failed to reset Creeper quest status: $e');
      }
    }
  }
}
