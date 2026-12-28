import '../../domain/entities/exercise_entity.dart';

abstract class ExerciseRepository {
  Stream<List<ExerciseEntity>> streamExercises(String familyId);
  Future<void> createExercise(ExerciseEntity exercise);
  Future<void> updateExercise(ExerciseEntity exercise);
  Future<void> deleteExercise(String id);
  Future<void> completeExercise(String id, String childId, String dateStr, int points);
}
