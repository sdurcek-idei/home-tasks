import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/exercise_entity.dart';
import '../../domain/repositories/exercise_repository.dart';

class ExerciseProvider extends ChangeNotifier {
  final ExerciseRepository _repository;
  
  List<ExerciseEntity> _exercises = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<ExerciseEntity>>? _subscription;

  ExerciseProvider(this._repository);

  List<ExerciseEntity> get exercises => _exercises;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void subscribeToExercises(String familyId) {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription?.cancel();
    _subscription = _repository.streamExercises(familyId).listen(
      (list) {
        _exercises = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (err) {
        _isLoading = false;
        _errorMessage = err.toString();
        notifyListeners();
      },
    );
  }

  Future<void> createExercise({
    required String familyId,
    required String title,
    required String description,
    String? videoUrl,
    required int points,
  }) async {
    _errorMessage = null;
    try {
      final exercise = ExerciseEntity(
        id: const Uuid().v4(),
        familyId: familyId,
        title: title,
        description: description,
        videoUrl: videoUrl,
        points: points,
        createdAt: DateTime.now(),
      );
      await _repository.createExercise(exercise);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateExercise(ExerciseEntity exercise) async {
    _errorMessage = null;
    try {
      await _repository.updateExercise(exercise);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteExercise(String id) async {
    _errorMessage = null;
    try {
      await _repository.deleteExercise(id);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> completeExercise(String id, String childId, String dateStr, int points) async {
    _errorMessage = null;
    try {
      await _repository.completeExercise(id, childId, dateStr, points);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
