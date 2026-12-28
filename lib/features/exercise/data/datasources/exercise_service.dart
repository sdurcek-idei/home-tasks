import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/errors/failures.dart';
import '../../../../features/auth/data/datasources/auth_service.dart';
import '../models/exercise_model.dart';

class ExerciseService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Mock database in-memory
  static final List<ExerciseModel> _mockExercises = [
    ExerciseModel(
      id: 'exercise_mock_1',
      familyId: 'family_mock_id',
      title: 'Ranná rozcvička ☀️',
      description: 'Naštartuj svoj deň touto jednoduchou rozcvičkou:\n\n1. 10x hlboké drepy (daj si pozor na rovný chrbát)\n2. 10x skákanie "jumping jacks" (panák)\n3. 15 sekúnd vzpor (plank) na predlaktiach\n4. Krátke vydýchanie.',
      videoUrl: 'https://www.youtube.com/watch?v=kYJal7c_ZcE',
      points: 10,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      completions: const {},
    ),
    ExerciseModel(
      id: 'exercise_mock_2',
      familyId: 'family_mock_id',
      title: 'Zdravý chrbát a naťahovanie 🧘‍♂️',
      description: 'Cvičenie na uvoľnenie chrbtice po sedení pri počítači alebo škole:\n\n1. Pozícia "mačka / krava" (prehýbanie chrbta na štyroch) - 5x\n2. Pozícia "dieťaťa" (sed na pätách s natiahnutými rukami vpred) - drž 30 sekúnd\n3. Jemné krúženie hlavou a ramenami.',
      videoUrl: 'https://www.youtube.com/watch?v=Td6zFtMsk30',
      points: 15,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      completions: const {},
    ),
  ];

  static final StreamController<List<ExerciseModel>> _exercisesStreamController = StreamController<List<ExerciseModel>>.broadcast();

  ExerciseService() {
    if (AppConfig.useMockData) {
      _exercisesStreamController.add(_mockExercises);
    }
  }

  Stream<List<ExerciseModel>> streamExercises(String familyId) {
    if (AppConfig.useMockData) {
      // Filter mock exercises
      // Start with initial list
      Timer(const Duration(milliseconds: 100), () {
        _exercisesStreamController.add(List.from(_mockExercises));
      });
      return _exercisesStreamController.stream.map((list) =>
          list.where((e) => e.familyId == familyId).toList());
    }

    return _firestore
        .collection('exercises')
        .where('familyId', isEqualTo: familyId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ExerciseModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> saveExercise(ExerciseModel exercise) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final idx = _mockExercises.indexWhere((e) => e.id == exercise.id);
      if (idx != -1) {
        _mockExercises[idx] = exercise;
      } else {
        _mockExercises.add(exercise);
      }
      _exercisesStreamController.add(List.from(_mockExercises));
      return;
    }

    try {
      await _firestore.collection('exercises').doc(exercise.id).set(exercise.toMap());
    } catch (e) {
      throw DatabaseFailure("Failed to save exercise: $e");
    }
  }

  Future<void> deleteExercise(String id) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      _mockExercises.removeWhere((e) => e.id == id);
      _exercisesStreamController.add(List.from(_mockExercises));
      return;
    }

    try {
      await _firestore.collection('exercises').doc(id).delete();
    } catch (e) {
      throw DatabaseFailure("Failed to delete exercise: $e");
    }
  }

  Future<void> completeExercise(String id, String childId, String dateStr, int points) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final idx = _mockExercises.indexWhere((e) => e.id == id);
      if (idx != -1) {
        final exercise = _mockExercises[idx];
        final completions = Map<String, List<String>>.from(exercise.completions);
        final list = List<String>.from(completions[childId] ?? []);
        if (!list.contains(dateStr)) {
          list.add(dateStr);
          completions[childId] = list;
          _mockExercises[idx] = ExerciseModel.fromEntity(exercise.copyWith(completions: completions));
          
          // Increment points
          AuthService.mockUpdateChildPoints(childId, points);
          
          _exercisesStreamController.add(List.from(_mockExercises));
        }
      }
      return;
    }

    try {
      final docRef = _firestore.collection('exercises').doc(id);
      final userRef = _firestore.collection('users').doc(childId);

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists) {
          throw const DatabaseFailure("Exercise not found");
        }

        final data = doc.data()!;
        final completions = Map<String, dynamic>.from(data['completions'] ?? {});
        final childCompletions = List<String>.from(completions[childId] ?? []);

        if (childCompletions.contains(dateStr)) return;

        final userDoc = await transaction.get(userRef);

        childCompletions.add(dateStr);
        completions[childId] = childCompletions;

        transaction.update(docRef, {'completions': completions});
        if (userDoc.exists) {
          final currentPoints = (userDoc.data()?['points'] as num? ?? 0).toInt();
          transaction.update(userRef, {'points': currentPoints + points});
        }
      });
    } catch (e) {
      throw DatabaseFailure("Failed to complete exercise: $e");
    }
  }
}
