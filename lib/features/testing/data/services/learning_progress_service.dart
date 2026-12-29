import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/app_config.dart';
import '../../../auth/data/datasources/auth_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class LearningAttemptResult {
  final int previousEarned;
  final int newEarned;
  final int attemptPoints;
  final int maxPoints;
  final int pointsDelta; // positive = awarded, negative = penalty, 0 = free practice / no improvement
  final bool wasAlreadyMaxed;

  const LearningAttemptResult({
    required this.previousEarned,
    required this.newEarned,
    required this.attemptPoints,
    required this.maxPoints,
    required this.pointsDelta,
    required this.wasAlreadyMaxed,
  });

  bool get isNowMaxed => newEarned >= maxPoints;
  int get remainingPoints => (maxPoints - newEarned) < 0 ? 0 : (maxPoints - newEarned);
}

class LearningProgressService {
  // In-memory store for Mock Mode: "$familyId|$childId|$moduleId" -> earnedPoints
  static final Map<String, int> _mockEarned = {};

  static String _docId(String childId, String moduleId) => '${childId}_$moduleId';
  static String _mockKey(String familyId, String childId, String moduleId) =>
      '$familyId|$childId|$moduleId';

  /// Loads a map of moduleId -> earnedPoints for a child in a family.
  static Future<Map<String, int>> loadEarnedPointsForChild({
    required String familyId,
    required String childId,
  }) async {
    if (familyId.isEmpty || childId.isEmpty) return {};

    if (AppConfig.useMockData) {
      final prefix = '$familyId|$childId|';
      final result = <String, int>{};
      _mockEarned.forEach((k, v) {
        if (k.startsWith(prefix)) {
          result[k.substring(prefix.length)] = v;
        }
      });
      return result;
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('families')
          .doc(familyId)
          .collection('learning_progress')
          .where('childId', isEqualTo: childId)
          .get();

      final result = <String, int>{};
      for (final doc in snap.docs) {
        final data = doc.data();
        final modId = data['moduleId'] as String?;
        final earned = (data['earnedPoints'] as num? ?? 0).toInt();
        if (modId != null && modId.isNotEmpty) {
          result[modId] = earned;
        }
      }
      return result;
    } catch (e) {
      debugPrint('Failed to load learning progress: $e');
      return {};
    }
  }

  /// Records a completed attempt with high-water mark top-up points.
  /// - If [failed] is true (e.g., Creeper exploded):
  ///   - If child already earned full [maxPoints], NO penalty is applied (free practice!).
  ///   - Otherwise applies -[penaltyPoints] (clamped at >= 0).
  /// - If [failed] is false:
  ///   - Computes delta = max(0, clampedAttemptPoints - previousEarned).
  ///   - Awards ONLY [delta] to user's points and updates earnedPoints = max(previousEarned, clampedAttemptPoints).
  static Future<LearningAttemptResult> recordAttempt({
    required String familyId,
    required String childId,
    required String moduleId,
    required String moduleType, // 'pc' | 'creeper'
    required int attemptPoints,
    required int maxPoints,
    bool failed = false,
    int penaltyPoints = 0,
    required AuthProvider authProvider,
  }) async {
    final safeMax = maxPoints < 0 ? 0 : maxPoints;
    final clampedAttempt = attemptPoints.clamp(0, safeMax);

    if (AppConfig.useMockData) {
      final key = _mockKey(familyId, childId, moduleId);
      final prev = _mockEarned[key] ?? 0;
      final alreadyMaxed = prev >= safeMax && safeMax > 0;

      int delta = 0;
      int nextEarned = prev;

      if (failed) {
        if (!alreadyMaxed && penaltyPoints > 0) {
          delta = -penaltyPoints;
          AuthService.mockUpdateChildPoints(childId, delta);
        }
      } else {
        if (clampedAttempt > prev) {
          delta = clampedAttempt - prev;
          nextEarned = clampedAttempt;
          _mockEarned[key] = nextEarned;
          AuthService.mockUpdateChildPoints(childId, delta);
        }
      }

      await authProvider.reloadCurrentUser();
      return LearningAttemptResult(
        previousEarned: prev,
        newEarned: nextEarned,
        attemptPoints: failed ? 0 : clampedAttempt,
        maxPoints: safeMax,
        pointsDelta: delta,
        wasAlreadyMaxed: alreadyMaxed,
      );
    }

    int previousEarned = 0;
    int newEarned = 0;
    int appliedDelta = 0;
    bool wasAlreadyMaxed = false;

    try {
      final db = FirebaseFirestore.instance;
      final progressRef = db
          .collection('families')
          .doc(familyId)
          .collection('learning_progress')
          .doc(_docId(childId, moduleId));
      final userRef = db.collection('users').doc(childId);

      await db.runTransaction((transaction) async {
        final progSnap = await transaction.get(progressRef);
        final userSnap = await transaction.get(userRef);

        previousEarned = progSnap.exists
            ? (progSnap.data()?['earnedPoints'] as num? ?? 0).toInt()
            : 0;
        final attempts = progSnap.exists
            ? (progSnap.data()?['attempts'] as num? ?? 0).toInt()
            : 0;
        wasAlreadyMaxed = previousEarned >= safeMax && safeMax > 0;

        newEarned = previousEarned;
        appliedDelta = 0;

        if (failed) {
          if (!wasAlreadyMaxed && penaltyPoints > 0 && userSnap.exists) {
            final currentPts = (userSnap.data()?['points'] as num? ?? 0).toInt();
            final nextPts = (currentPts - penaltyPoints) < 0 ? 0 : (currentPts - penaltyPoints);
            appliedDelta = nextPts - currentPts;
            transaction.update(userRef, {'points': nextPts});
          }
        } else {
          if (clampedAttempt > previousEarned) {
            appliedDelta = clampedAttempt - previousEarned;
            newEarned = clampedAttempt;
            if (userSnap.exists) {
              final currentPts = (userSnap.data()?['points'] as num? ?? 0).toInt();
              transaction.update(userRef, {'points': currentPts + appliedDelta});
            }
          }
        }

        transaction.set(
          progressRef,
          {
            'childId': childId,
            'moduleId': moduleId,
            'moduleType': moduleType,
            'earnedPoints': newEarned,
            'maxPoints': safeMax,
            'attempts': attempts + 1,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      });

      await authProvider.reloadCurrentUser();
    } catch (e) {
      debugPrint('Failed to record learning attempt: $e');
    }

    return LearningAttemptResult(
      previousEarned: previousEarned,
      newEarned: newEarned,
      attemptPoints: failed ? 0 : clampedAttempt,
      maxPoints: safeMax,
      pointsDelta: appliedDelta,
      wasAlreadyMaxed: wasAlreadyMaxed,
    );
  }

  /// Parent resets earned points for a specific module across all children in the family (or one child).
  static Future<void> resetModuleProgress({
    required String familyId,
    required String moduleId,
    String? childId,
  }) async {
    if (AppConfig.useMockData) {
      _mockEarned.removeWhere((k, _) {
        if (childId != null) {
          return k == _mockKey(familyId, childId, moduleId);
        }
        return k.startsWith('$familyId|') && k.endsWith('|$moduleId');
      });
      return;
    }

    try {
      final db = FirebaseFirestore.instance;
      Query<Map<String, dynamic>> query = db
          .collection('families')
          .doc(familyId)
          .collection('learning_progress')
          .where('moduleId', isEqualTo: moduleId);
      if (childId != null) {
        query = query.where('childId', isEqualTo: childId);
      }
      final snap = await query.get();
      final batch = db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Failed to reset module progress: $e');
    }
  }

  /// Parent resets ALL learning progress (PC + Creeper) for the family.
  static Future<void> resetAllProgressForFamily({
    required String familyId,
    String? moduleType,
  }) async {
    if (AppConfig.useMockData) {
      _mockEarned.removeWhere((k, _) => k.startsWith('$familyId|'));
      return;
    }

    try {
      final db = FirebaseFirestore.instance;
      Query<Map<String, dynamic>> query =
          db.collection('families').doc(familyId).collection('learning_progress');
      if (moduleType != null) {
        query = query.where('moduleType', isEqualTo: moduleType);
      }
      final snap = await query.get();
      final batch = db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Failed to reset all family learning progress: $e');
    }
  }
}
