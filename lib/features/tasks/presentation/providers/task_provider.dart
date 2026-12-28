import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';

class TaskProvider extends ChangeNotifier {
  final TaskRepository _taskRepository;
  
  List<TaskEntity> _tasks = [];
  List<Map<String, dynamic>> _templates = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<TaskEntity>>? _tasksSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _templatesSubscription;

  List<TaskEntity> get tasks => _tasks;
  List<Map<String, dynamic>> get templates => _templates;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  TaskProvider(this._taskRepository);

  /// Subscribes to tasks assigned to a specific child
  void subscribeToTasksForChild(String childId) {
    _cancelSubscription();
    _isLoading = true;
    notifyListeners();

    _tasksSubscription = _taskRepository.streamTasksForChild(childId).listen(
      (taskList) {
        _tasks = taskList;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (err) {
        _errorMessage = err.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Subscribes to tasks managed/created by a parent
  void subscribeToTasksForParent(String parentId) {
    _cancelSubscription();
    _isLoading = true;
    notifyListeners();

    _tasksSubscription = _taskRepository.streamTasksForParent(parentId).listen(
      (taskList) {
        _tasks = taskList;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (err) {
        _errorMessage = err.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Subscribes to task templates for a family
  void subscribeToTemplates(String familyId) {
    _templatesSubscription?.cancel();
    _templatesSubscription = _taskRepository.streamTaskTemplates(familyId).listen(
      (event) {
        _templates = event;
        notifyListeners();
      },
      onError: (err) {
        _errorMessage = err.toString();
        notifyListeners();
      },
    );
  }

  Future<void> createTask({
    required String title,
    required String description,
    required int points,
    required String childId,
    required String parentId,
    required String familyId,
    DateTime? dueDate,
    bool requiresPhotoProof = false,
    String scheduleType = 'oneTime',
    List<SubTask> subTasks = const [],
    List<int> scheduleDays = const [],
    bool isMandatory = true,
    String taskType = 'chore',
    String timeOfDay = 'any',
    String priority = 'medium',
    String iconKey = 'default',
    bool saveAsTemplate = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final task = TaskEntity(
        id: const Uuid().v4(),
        title: title,
        description: description,
        points: points,
        status: TaskStatus.pending,
        assignedTo: childId,
        createdBy: parentId,
        familyId: familyId,
        dueDate: dueDate,
        requiresPhotoProof: requiresPhotoProof,
        scheduleType: scheduleType,
        subTasks: subTasks,
        scheduleDays: scheduleDays,
        isMandatory: isMandatory,
        taskType: taskType,
        timeOfDay: timeOfDay,
        priority: priority,
        iconKey: iconKey,
      );

      await _taskRepository.createTask(task);

      if (saveAsTemplate) {
        final template = {
          'id': const Uuid().v4(),
          'title': title,
          'description': description,
          'points': points,
          'requiresPhotoProof': requiresPhotoProof,
          'isMandatory': isMandatory,
          'taskType': taskType,
          'timeOfDay': timeOfDay,
          'priority': priority,
          'iconKey': iconKey,
          'subTasks': subTasks.map((e) => e.toMap()).toList(),
        };
        await _taskRepository.createTaskTemplate(familyId, template);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTask({
    required String taskId,
    required String title,
    required String description,
    required int points,
    required String childId,
    required String parentId,
    required String familyId,
    required TaskStatus status,
    DateTime? dueDate,
    bool requiresPhotoProof = false,
    String scheduleType = 'oneTime',
    List<SubTask> subTasks = const [],
    List<int> scheduleDays = const [],
    bool isMandatory = true,
    String taskType = 'chore',
    String timeOfDay = 'any',
    String priority = 'medium',
    String iconKey = 'default',
    DateTime? completedAt,
    DateTime? approvedAt,
    String? proofImageUrl,
    String? lastCompletedDate,
    String? lastApprovedDate,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      TaskEntity? existing;
      for (final t in _tasks) {
        if (t.id == taskId) {
          existing = t;
          break;
        }
      }

      final task = TaskEntity(
        id: taskId,
        title: title,
        description: description,
        points: points,
        status: status,
        assignedTo: childId,
        createdBy: parentId,
        familyId: familyId,
        dueDate: dueDate,
        requiresPhotoProof: requiresPhotoProof,
        scheduleType: scheduleType,
        subTasks: subTasks,
        scheduleDays: scheduleDays,
        isMandatory: isMandatory,
        taskType: taskType,
        timeOfDay: timeOfDay,
        priority: priority,
        iconKey: iconKey,
        completedAt: completedAt,
        approvedAt: approvedAt,
        proofImageUrl: proofImageUrl,
        lastCompletedDate: lastCompletedDate,
        lastApprovedDate: lastApprovedDate,
        excludedDates: existing?.excludedDates ?? const [],
        completions: existing?.completions ?? const {},
        dutySubmissions: existing?.dutySubmissions ?? const [],
      );

      await _taskRepository.updateTask(task);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteTask(String taskId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _taskRepository.deleteTask(taskId);
      _tasks.removeWhere((t) => t.id == taskId);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> excludeTaskDate(String taskId, String dateStr) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _taskRepository.excludeTaskDate(taskId, dateStr);
      final idx = _tasks.indexWhere((t) => t.id == taskId);
      if (idx != -1) {
        final task = _tasks[idx];
        final newExcluded = List<String>.from(task.excludedDates);
        if (!newExcluded.contains(dateStr)) {
          newExcluded.add(dateStr);
        }
        _tasks[idx] = task.copyWith(excludedDates: newExcluded);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> completeTask(String taskId, {String? proofImageUrl, String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.updateTaskStatus(taskId, TaskStatus.completed, proofImageUrl: proofImageUrl, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> rejectTask(String taskId, {String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.updateTaskStatus(taskId, TaskStatus.rejected, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> approveTask(String taskId, String childId, int points, {String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.approveTask(taskId, childId, points, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> penalizePriorityTask({required String taskId, required String childId, required int pointsToDeduct, String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.penalizePriorityTask(taskId: taskId, childId: childId, pointsToDeduct: pointsToDeduct, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleSubTaskStatus(String taskId, String subTaskId, bool isCompleted, {String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.updateSubTaskStatus(taskId, subTaskId, isCompleted, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> evaluateDuty(String taskId, String childId, bool wasCompleted, int points, {String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.evaluateDuty(taskId, childId, wasCompleted, points, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> evaluateDutySubmission(String taskId, String submissionId, bool approved) async {
    _errorMessage = null;
    try {
      await _taskRepository.evaluateDutySubmission(taskId, submissionId, approved);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> claimAndCompleteDuty(String taskId, String childId, {String? note, String? proofImageUrl, String? dateStr}) async {
    _errorMessage = null;
    try {
      await _taskRepository.claimAndCompleteDuty(taskId, childId, note: note, proofImageUrl: proofImageUrl, dateStr: dateStr);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> unlockStreakTheme(String childId, String themeId, int cost) async {
    _errorMessage = null;
    try {
      await _taskRepository.unlockStreakTheme(childId, themeId, cost);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> setActiveStreakTheme(String childId, String themeId) async {
    _errorMessage = null;
    try {
      await _taskRepository.setActiveStreakTheme(childId, themeId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteTaskTemplate(String familyId, String templateId) async {
    _errorMessage = null;
    try {
      await _taskRepository.deleteTaskTemplate(familyId, templateId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateTaskTemplate(String familyId, Map<String, dynamic> template) async {
    _errorMessage = null;
    try {
      await _taskRepository.createTaskTemplate(familyId, template);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  void _cancelSubscription() {
    _tasksSubscription?.cancel();
    _tasksSubscription = null;
    _templatesSubscription?.cancel();
    _templatesSubscription = null;
    _tasks = [];
  }

  @override
  void dispose() {
    _cancelSubscription();
    super.dispose();
  }
}
