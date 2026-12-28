import 'dart:async';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/database_service.dart';
import '../models/task_model.dart';

class TaskRepositoryImpl implements TaskRepository {
  final DatabaseService _databaseService;

  TaskRepositoryImpl(this._databaseService);

  @override
  Future<void> createTask(TaskEntity task) async {
    final model = TaskModel.fromEntity(task);
    await _databaseService.createTask(model);
  }

  @override
  Future<void> updateTask(TaskEntity task) async {
    final model = TaskModel.fromEntity(task);
    await _databaseService.updateTask(model);
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _databaseService.deleteTask(taskId);
  }

  @override
  Future<void> excludeTaskDate(String taskId, String dateStr) async {
    await _databaseService.excludeTaskDate(taskId, dateStr);
  }

  @override
  Future<List<TaskEntity>> getTasksForChild(String childId) async {
    final list = await _databaseService.getTasksForChild(childId);
    return list.map((e) => e as TaskEntity).toList();
  }

  @override
  Future<List<TaskEntity>> getTasksForParent(String parentId) async {
    final list = await _databaseService.getTasksForParent(parentId);
    return list.map((e) => e as TaskEntity).toList();
  }

  @override
  Future<void> updateTaskStatus(String taskId, TaskStatus status, {String? proofImageUrl, String? dateStr}) async {
    await _databaseService.updateTaskStatus(taskId, status, proofImageUrl: proofImageUrl, dateStr: dateStr);
  }

  @override
  Future<void> approveTask(String taskId, String childId, int points, {String? dateStr}) async {
    await _databaseService.approveTask(taskId, childId, points, dateStr: dateStr);
  }

  @override
  Stream<List<TaskEntity>> streamTasksForChild(String childId) {
    return _databaseService.streamTasksForChild(childId)
        .map((list) => list.map((e) => e as TaskEntity).toList());
  }

  @override
  Stream<List<TaskEntity>> streamTasksForParent(String parentId) {
    return _databaseService.streamTasksForParent(parentId)
        .map((list) => list.map((e) => e as TaskEntity).toList());
  }

  @override
  Future<void> updateSubTaskStatus(String taskId, String subTaskId, bool isCompleted, {String? dateStr}) async {
    await _databaseService.updateSubTaskStatus(taskId, subTaskId, isCompleted, dateStr: dateStr);
  }

  @override
  Future<void> evaluateDuty(String taskId, String childId, bool wasCompleted, int points, {String? dateStr}) async {
    await _databaseService.evaluateDuty(taskId, childId, wasCompleted, points, dateStr: dateStr);
  }

  @override
  Future<void> evaluateDutySubmission(String taskId, String submissionId, bool approved) async {
    await _databaseService.evaluateDutySubmission(taskId, submissionId, approved);
  }

  @override
  Future<void> claimAndCompleteDuty(String taskId, String childId, {String? note, String? proofImageUrl, String? dateStr}) async {
    await _databaseService.claimAndCompleteDuty(taskId, childId, note: note, proofImageUrl: proofImageUrl, dateStr: dateStr);
  }

  @override
  Stream<List<Map<String, dynamic>>> streamTaskTemplates(String familyId) {
    return _databaseService.streamTaskTemplates(familyId);
  }

  @override
  Future<void> createTaskTemplate(String familyId, Map<String, dynamic> template) async {
    await _databaseService.createTaskTemplate(familyId, template);
  }

  @override
  Future<void> deleteTaskTemplate(String familyId, String templateId) async {
    await _databaseService.deleteTaskTemplate(familyId, templateId);
  }

  @override
  Future<void> unlockStreakTheme(String childId, String themeId, int cost) async {
    await _databaseService.unlockStreakTheme(childId, themeId, cost);
  }

  @override
  Future<void> setActiveStreakTheme(String childId, String themeId) async {
    await _databaseService.setActiveStreakTheme(childId, themeId);
  }

  @override
  Future<void> penalizePriorityTask({required String taskId, required String childId, required int pointsToDeduct, String? dateStr}) async {
    await _databaseService.penalizePriorityTask(taskId: taskId, childId: childId, pointsToDeduct: pointsToDeduct, dateStr: dateStr);
  }
}
