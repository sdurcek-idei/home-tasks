import '../../domain/entities/exercise_entity.dart';
import '../../domain/repositories/exercise_repository.dart';
import '../datasources/exercise_service.dart';
import '../models/exercise_model.dart';

class ExerciseRepositoryImpl implements ExerciseRepository {
  final ExerciseService _service;

  ExerciseRepositoryImpl(this._service);

  @override
  Stream<List<ExerciseEntity>> streamExercises(String familyId) {
    return _service.streamExercises(familyId).map((list) =>
        list.map((e) => e as ExerciseEntity).toList());
  }

  @override
  Future<void> createExercise(ExerciseEntity exercise) async {
    await _service.saveExercise(ExerciseModel.fromEntity(exercise));
  }

  @override
  Future<void> updateExercise(ExerciseEntity exercise) async {
    await _service.saveExercise(ExerciseModel.fromEntity(exercise));
  }

  @override
  Future<void> deleteExercise(String id) async {
    await _service.deleteExercise(id);
  }

  @override
  Future<void> completeExercise(String id, String childId, String dateStr, int points) async {
    await _service.completeExercise(id, childId, dateStr, points);
  }
}
