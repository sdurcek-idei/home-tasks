import '../entities/task_entity.dart';

abstract class TaskRepository {
  Future<void> createTask(TaskEntity task);
  Future<void> updateTask(TaskEntity task);
  Future<void> deleteTask(String taskId);
  Future<void> excludeTaskDate(String taskId, String dateStr);
  Future<List<TaskEntity>> getTasksForChild(String childId);
  Future<List<TaskEntity>> getTasksForParent(String parentId);
  Future<void> updateTaskStatus(String taskId, TaskStatus status, {String? proofImageUrl, String? dateStr});
  Future<void> approveTask(String taskId, String childId, int points, {String? dateStr});
  Stream<List<TaskEntity>> streamTasksForChild(String childId);
  Stream<List<TaskEntity>> streamTasksForParent(String parentId);
  Future<void> updateSubTaskStatus(String taskId, String subTaskId, bool isCompleted, {String? dateStr});
  Future<void> evaluateDuty(String taskId, String childId, bool wasCompleted, int points, {String? dateStr});
  Future<void> evaluateDutySubmission(String taskId, String submissionId, bool approved);
  Future<void> claimAndCompleteDuty(String taskId, String childId, {String? note, String? proofImageUrl, String? dateStr});
  Stream<List<Map<String, dynamic>>> streamTaskTemplates(String familyId);
  Future<void> createTaskTemplate(String familyId, Map<String, dynamic> template);
  Future<void> deleteTaskTemplate(String familyId, String templateId);
  Future<void> unlockStreakTheme(String childId, String themeId, int cost);
  Future<void> setActiveStreakTheme(String childId, String themeId);
  Future<void> penalizePriorityTask({required String taskId, required String childId, required int pointsToDeduct, String? dateStr});
}
