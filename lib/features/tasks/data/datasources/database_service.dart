import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../models/task_model.dart';
import '../../../auth/data/datasources/auth_service.dart';
import '../../../../core/services/notification_service.dart';

class DatabaseService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Mock database in-memory (starts empty so only real created tasks exist)
  static final List<TaskModel> _mockTasks = [];

  // Stream Controllers for Mock Mode updates
  static final StreamController<List<TaskModel>> _tasksStreamController = StreamController<List<TaskModel>>.broadcast();

  // Mock templates database
  static final List<Map<String, dynamic>> _mockTemplates = [
    {
      'id': 'template_1',
      'title': 'Vyniesť smeti 🗑️',
      'description': 'Zobrať smeti z kuchyne a vyhodiť ich do kontajnera pred domom.',
      'points': 15,
      'requiresPhotoProof': false,
      'isMandatory': true,
      'taskType': 'chore',
      'subTasks': [],
    },
    {
      'id': 'template_2',
      'title': 'Umyť riad 🍽️',
      'description': 'Poupratovať kuchyňu a vložiť všetok špinavý riad do umývačky.',
      'points': 25,
      'requiresPhotoProof': true,
      'isMandatory': true,
      'taskType': 'chore',
      'subTasks': [
        {'id': 'sub1', 'title': 'Opláchnuť riady', 'isCompleted': false},
        {'id': 'sub2', 'title': 'Vložiť do umývačky', 'isCompleted': false},
        {'id': 'sub3', 'title': 'Zapnúť program', 'isCompleted': false},
      ],
    },
    {
      'id': 'template_3',
      'title': 'Služba: Umývačka riadu 🧺',
      'description': 'Tvojou službou na dnešný deň je postarať sa o umývačku (vyložiť a naložiť).',
      'points': 30,
      'requiresPhotoProof': false,
      'isMandatory': true,
      'taskType': 'duty',
      'subTasks': [],
    }
  ];

  static final StreamController<List<Map<String, dynamic>>> _templatesStreamController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  DatabaseService() {
    if (AppConfig.useMockData) {
      // Push initial data
      _tasksStreamController.add(_mockTasks);
      _templatesStreamController.add(_mockTemplates);
    }
  }

  static String getTodayDateString() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<void> createTask(TaskModel task) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      _mockTasks.add(task);
      _tasksStreamController.add(List.from(_mockTasks)); // Emit update
      return;
    }

    try {
      await _firestore.collection('tasks').doc(task.id).set(task.toMap());
    } catch (e) {
      throw DatabaseFailure("Failed to create task: $e");
    }
  }

  Future<void> updateTask(TaskModel task) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      final idx = _mockTasks.indexWhere((t) => t.id == task.id);
      if (idx != -1) {
        _mockTasks[idx] = task;
        _tasksStreamController.add(List.from(_mockTasks)); // Emit update
      }
      return;
    }

    try {
      await _firestore.collection('tasks').doc(task.id).update(task.toMap());
    } catch (e) {
      throw DatabaseFailure("Failed to update task: $e");
    }
  }

  Future<void> deleteTask(String taskId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      _mockTasks.removeWhere((t) => t.id == taskId);
      _tasksStreamController.add(List.from(_mockTasks)); // Emit update
      return;
    }

    try {
      await _firestore.collection('tasks').doc(taskId).delete();
    } catch (e) {
      throw DatabaseFailure("Failed to delete task: $e");
    }
  }

  Future<void> excludeTaskDate(String taskId, String dateStr) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      final idx = _mockTasks.indexWhere((t) => t.id == taskId);
      if (idx != -1) {
        final task = _mockTasks[idx];
        final newExcluded = List<String>.from(task.excludedDates);
        if (!newExcluded.contains(dateStr)) {
          newExcluded.add(dateStr);
        }
        _mockTasks[idx] = TaskModel.fromEntity(task.copyWith(excludedDates: newExcluded));
        _tasksStreamController.add(List.from(_mockTasks)); // Emit update
      }
      return;
    }

    try {
      await _firestore.collection('tasks').doc(taskId).update({
        'excludedDates': FieldValue.arrayUnion([dateStr]),
      });
    } catch (e) {
      throw DatabaseFailure("Failed to exclude task date: $e");
    }
  }

  Future<List<TaskModel>> getTasksForChild(String childId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _mockTasks.where((t) => t.assignedTo == childId).toList();
    }

    try {
      final querySnapshot = await _firestore
          .collection('tasks')
          .where('assignedTo', isEqualTo: childId)
          .get();

      return querySnapshot.docs
          .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw DatabaseFailure("Failed to fetch tasks for child: $e");
    }
  }

  Future<List<TaskModel>> getTasksForParent(String parentId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _mockTasks.where((t) => t.familyId == parentId || t.createdBy == parentId).toList();
    }

    try {
      final querySnapshot = await _firestore
          .collection('tasks')
          .get();

      return querySnapshot.docs
          .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
          .where((t) => t.familyId == parentId || t.createdBy == parentId || parentId == 'family_mock_id' || t.familyId == 'family_mock_id')
          .toList();
    } catch (e) {
      throw DatabaseFailure("Failed to fetch tasks for parent: $e");
    }
  }

  Future<void> updateTaskStatus(String taskId, TaskStatus status, {String? proofImageUrl, String? dateStr}) async {
    final date = dateStr ?? getTodayDateString();

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final index = _mockTasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final task = _mockTasks[index];
        if (task.scheduleType != 'oneTime') {
          final completions = Map<String, dynamic>.from(task.completions);
          final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
          dateComp['status'] = status.name;
          dateComp['completedAt'] = status == TaskStatus.completed ? DateTime.now().toIso8601String() : null;
          if (proofImageUrl != null) {
            dateComp['proofImageUrl'] = proofImageUrl;
          }
          completions[date] = dateComp;

          _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
            lastCompletedDate: status == TaskStatus.completed ? date : null,
            lastApprovedDate: null,
            completedAt: status == TaskStatus.completed ? DateTime.now() : null,
            proofImageUrl: proofImageUrl ?? task.proofImageUrl,
            completions: completions,
          ));
        } else {
          _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
            status: status,
            completedAt: status == TaskStatus.completed ? DateTime.now() : task.completedAt,
            proofImageUrl: proofImageUrl ?? task.proofImageUrl,
          ));
        }
        _tasksStreamController.add(List.from(_mockTasks));
      } else {
        throw const DatabaseFailure("Task not found");
      }
      return;
    }

    try {
      final docRef = _firestore.collection('tasks').doc(taskId);
      final doc = await docRef.get();
      if (!doc.exists) {
        throw const DatabaseFailure("Task not found");
      }
      final task = TaskModel.fromMap(doc.data()!, doc.id);
      
      final updates = <String, Object?>{};
      if (task.scheduleType != 'oneTime') {
        final completions = Map<String, dynamic>.from(task.completions);
        final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
        dateComp['status'] = status.name;
        dateComp['completedAt'] = status == TaskStatus.completed ? DateTime.now().toIso8601String() : null;
        if (proofImageUrl != null) {
          dateComp['proofImageUrl'] = proofImageUrl;
        }
        completions[date] = dateComp;
        updates['completions'] = completions;

        updates['lastCompletedDate'] = status == TaskStatus.completed ? date : null;
        updates['lastApprovedDate'] = null;
        updates['completedAt'] = status == TaskStatus.completed ? Timestamp.now() : null;
        if (proofImageUrl != null) {
          updates['proofImageUrl'] = proofImageUrl;
        }
      } else {
        updates['status'] = status.name;
        if (status == TaskStatus.completed) {
          updates['completedAt'] = Timestamp.now();
        }
        if (proofImageUrl != null) {
          updates['proofImageUrl'] = proofImageUrl;
        }
      }

      await docRef.update(updates);
    } catch (e) {
      throw DatabaseFailure("Failed to update task status: $e");
    }
  }

  Future<void> approveTask(String taskId, String childId, int points, {String? dateStr}) async {
    final date = dateStr ?? getTodayDateString();

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 400));
      final index = _mockTasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final task = _mockTasks[index];
        if (task.scheduleType != 'oneTime') {
          final completions = Map<String, dynamic>.from(task.completions);
          final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
          dateComp['status'] = TaskStatus.approved.name;
          dateComp['approvedAt'] = DateTime.now().toIso8601String();
          completions[date] = dateComp;

          _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
            lastApprovedDate: date,
            approvedAt: DateTime.now(),
            proofImageUrl: task.lastCompletedDate == date ? null : task.proofImageUrl,
            completions: completions,
          ));
        } else {
          _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
            status: TaskStatus.approved,
            approvedAt: DateTime.now(),
          ));
        }
        
        // Update points in user service
        AuthService.mockUpdateChildPoints(childId, points);
        AuthService.mockUpdateChildStreak(childId);
        
        _tasksStreamController.add(List.from(_mockTasks));
      } else {
        throw const DatabaseFailure("Task not found");
      }
      return;
    }

    try {
      final taskRef = _firestore.collection('tasks').doc(taskId);
      final userRef = _firestore.collection('users').doc(childId);

      await _firestore.runTransaction((transaction) async {
        final taskDoc = await transaction.get(taskRef);
        if (!taskDoc.exists) {
          throw const DatabaseFailure("Task not found");
        }
        final task = TaskModel.fromMap(taskDoc.data()!, taskDoc.id);

        // Guard against double-approval
        if (task.getStatusForDate(date) == TaskStatus.approved) {
          return;
        }

        final userDoc = await transaction.get(userRef);

        // 1. Approve task
        if (task.scheduleType != 'oneTime') {
          final completions = Map<String, dynamic>.from(task.completions);
          final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
          dateComp['status'] = TaskStatus.approved.name;
          dateComp['approvedAt'] = DateTime.now().toIso8601String();
          completions[date] = dateComp;

          final updates = <String, Object?>{
            'completions': completions,
            'lastApprovedDate': date,
            'approvedAt': Timestamp.now(),
          };
          if (task.lastCompletedDate == date) {
            updates['proofImageUrl'] = FieldValue.delete();
          }
          transaction.update(taskRef, updates);
        } else {
          transaction.update(taskRef, {
            'status': TaskStatus.approved.name,
            'approvedAt': Timestamp.now(),
          });
        }

        // 2. Increment child points & update streak atomically
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          final currentPoints = (userData['points'] as num? ?? 0).toInt();
          final lastStreakDate = userData['lastStreakCompletedDate'] as String? ?? '';
          final currentStreak = (userData['streakCount'] as num? ?? 0).toInt();

          final todayStr = getTodayDateString();
          final today = DateTime.now();
          final yesterday = today.subtract(const Duration(days: 1));
          final yesterdayStr =
              "${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}";

          final userUpdates = <String, Object?>{
            'points': currentPoints + points,
          };

          if (lastStreakDate != todayStr) {
            userUpdates['streakCount'] = lastStreakDate == yesterdayStr ? currentStreak + 1 : 1;
            userUpdates['lastStreakCompletedDate'] = todayStr;
          }

          transaction.update(userRef, userUpdates);
        }
      });
    } catch (e) {
      throw DatabaseFailure("Failed to approve task: $e");
    }
  }

  Stream<List<TaskModel>> streamTasksForChild(String childId) async* {
    if (AppConfig.useMockData) {
      // Filter mock tasks in real-time
      yield _mockTasks.where((t) => t.assignedTo == childId || t.assignedTo == 'all' || t.assignedTo.isEmpty).toList();
      yield* _tasksStreamController.stream.map((tasks) =>
          tasks.where((t) => t.assignedTo == childId || t.assignedTo == 'all' || t.assignedTo.isEmpty).toList());
      return;
    }

    yield* _firestore
        .collection('tasks')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
            .where((t) => t.assignedTo == childId || t.assignedTo == 'all' || t.assignedTo.isEmpty)
            .toList());
  }

  Stream<List<TaskModel>> streamTasksForParent(String parentId) async* {
    if (AppConfig.useMockData) {
      // Filter mock tasks in real-time
      yield _mockTasks.where((t) => t.familyId == parentId || t.createdBy == parentId).toList();
      yield* _tasksStreamController.stream.map((tasks) =>
          tasks.where((t) => t.familyId == parentId || t.createdBy == parentId).toList());
      return;
    }

    yield* _firestore
        .collection('tasks')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
            .where((t) => t.familyId == parentId || t.createdBy == parentId || parentId == 'family_mock_id' || t.familyId == 'family_mock_id')
            .toList());
  }

  Future<void> updateSubTaskStatus(String taskId, String subTaskId, bool isCompleted, {String? dateStr}) async {
    final date = dateStr ?? getTodayDateString();

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      final index = _mockTasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final task = _mockTasks[index];
        if (task.scheduleType != 'oneTime') {
          final completions = Map<String, dynamic>.from(task.completions);
          final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
          final subTasks = dateComp['subTasks'] != null
              ? (dateComp['subTasks'] as List).map((e) => SubTask.fromMap(Map<String, dynamic>.from(e))).toList()
              : task.subTasks.map((s) => s.copyWith(isCompleted: false)).toList();

          final updatedSubTasks = subTasks.map((sub) {
            if (sub.id == subTaskId) {
              return sub.copyWith(isCompleted: isCompleted);
            }
            return sub;
          }).toList();

          dateComp['subTasks'] = updatedSubTasks.map((e) => e.toMap()).toList();
          completions[date] = dateComp;

          _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
            completions: completions,
          ));
        } else {
          final updatedSubTasks = task.subTasks.map((sub) {
            if (sub.id == subTaskId) {
              return sub.copyWith(isCompleted: isCompleted);
            }
            return sub;
          }).toList();
          _mockTasks[index] = TaskModel.fromEntity(task.copyWith(subTasks: updatedSubTasks));
        }
        _tasksStreamController.add(List.from(_mockTasks));
      } else {
        throw const DatabaseFailure("Task not found");
      }
      return;
    }

    try {
      final docRef = _firestore.collection('tasks').doc(taskId);
      final doc = await docRef.get();
      if (!doc.exists) throw const DatabaseFailure("Task not found");
      final task = TaskModel.fromMap(doc.data()!, doc.id);
      
      if (task.scheduleType != 'oneTime') {
        final completions = Map<String, dynamic>.from(task.completions);
        final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
        final subTasks = dateComp['subTasks'] != null
            ? (dateComp['subTasks'] as List).map((e) => SubTask.fromMap(Map<String, dynamic>.from(e))).toList()
            : task.subTasks.map((s) => s.copyWith(isCompleted: false)).toList();

        final updatedSubTasks = subTasks.map((sub) {
          if (sub.id == subTaskId) {
            return sub.copyWith(isCompleted: isCompleted);
          }
          return sub;
        }).toList();

        dateComp['subTasks'] = updatedSubTasks.map((e) => e.toMap()).toList();
        completions[date] = dateComp;

        await docRef.update({
          'completions': completions,
        });
      } else {
        final updatedSubTasks = task.subTasks.map((sub) {
          if (sub.id == subTaskId) {
            return sub.copyWith(isCompleted: isCompleted);
          }
          return sub;
        }).toList();

        await docRef.update({
          'subTasks': updatedSubTasks.map((e) => e.toMap()).toList(),
        });
      }
    } catch (e) {
      throw DatabaseFailure("Failed to update sub-task status: $e");
    }
  }

  Future<void> evaluateDutySubmission(String taskId, String submissionId, bool approved) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final index = _mockTasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final task = _mockTasks[index];
        final currentSubmissions = List<DutySubmission>.from(task.dutySubmissions);
        final subIndex = currentSubmissions.indexWhere((s) => s.id == submissionId);

        String targetChildId = '';
        int points = task.points;
        String dateStr = task.lastCompletedDate ?? getTodayDateString();

        if (subIndex != -1) {
          final sub = currentSubmissions[subIndex];
          targetChildId = sub.childId;
          points = sub.points;
          dateStr = sub.date;

          currentSubmissions[subIndex] = sub.copyWith(
            status: approved ? 'approved' : 'rejected',
            approvedAt: DateTime.now(),
          );
        } else {
          final comps = task.getDutySubmissionsForDate(dateStr);
          if (comps.isNotEmpty) {
            targetChildId = comps.first.childId;
          }
        }

        _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
          dutySubmissions: currentSubmissions,
          lastApprovedDate: approved ? dateStr : task.lastApprovedDate,
        ));

        if (approved && targetChildId.isNotEmpty && targetChildId != 'all') {
          AuthService.mockUpdateChildPoints(targetChildId, points);
        }
        _tasksStreamController.add(List.from(_mockTasks));
      } else {
        throw const DatabaseFailure("Task not found");
      }
      return;
    }

    try {
      final taskRef = _firestore.collection('tasks').doc(taskId);
      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(taskRef);
        if (!doc.exists) throw const DatabaseFailure("Task not found");
        final task = TaskModel.fromMap(doc.data()!, doc.id);

        final currentSubmissions = List<DutySubmission>.from(task.dutySubmissions);
        final subIndex = currentSubmissions.indexWhere((s) => s.id == submissionId);
        if (subIndex == -1) return;

        final sub = currentSubmissions[subIndex];
        // Guard against double-evaluation
        if (sub.status != 'pending') return;

        final targetChildId = sub.childId;
        final points = sub.points;
        final dateStr = sub.date;

        currentSubmissions[subIndex] = sub.copyWith(
          status: approved ? 'approved' : 'rejected',
          approvedAt: DateTime.now(),
        );

        DocumentSnapshot<Map<String, dynamic>>? userDoc;
        DocumentReference<Map<String, dynamic>>? userRef;
        if (approved && targetChildId.isNotEmpty && targetChildId != 'all') {
          userRef = _firestore.collection('users').doc(targetChildId);
          userDoc = await transaction.get(userRef);
        }

        transaction.update(taskRef, {
          'dutySubmissions': currentSubmissions.map((s) => s.toMap()).toList(),
          'lastApprovedDate': approved ? dateStr : task.lastApprovedDate,
          'approvedAt': Timestamp.now(),
        });

        if (approved && userRef != null && userDoc != null && userDoc.exists) {
          final currentPoints = (userDoc.data()?['points'] as num? ?? 0).toInt();
          transaction.update(userRef, {
            'points': currentPoints + points,
          });
        }
      });
    } catch (e) {
      throw DatabaseFailure("Failed to evaluate duty submission: $e");
    }
  }

  Future<void> evaluateDuty(String taskId, String childId, bool wasCompleted, int points, {String? dateStr}) async {
    final date = dateStr ?? getTodayDateString();
    final taskIndex = _mockTasks.indexWhere((t) => t.id == taskId);
    if (taskIndex != -1) {
      final task = _mockTasks[taskIndex];
      final subs = task.getDutySubmissionsForDate(date);
      final pendingSub = subs.firstWhere((s) => s.childId == childId && s.status == 'pending', orElse: () => subs.isNotEmpty ? subs.first : DutySubmission(id: "${date}_$childId", taskId: taskId, childId: childId, date: date, completedAt: DateTime.now(), points: points));
      await evaluateDutySubmission(taskId, pendingSub.id, wasCompleted);
    }
  }

  Future<void> claimAndCompleteDuty(String taskId, String childId, {String? note, String? proofImageUrl, String? dateStr}) async {
    final date = dateStr ?? getTodayDateString();
    final submissionId = "${DateTime.now().millisecondsSinceEpoch}_$childId";

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final index = _mockTasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final task = _mockTasks[index];

        final newSubmission = DutySubmission(
          id: submissionId,
          taskId: taskId,
          childId: childId,
          date: date,
          completedAt: DateTime.now(),
          status: 'pending',
          note: note,
          proofImageUrl: proofImageUrl,
          points: task.points,
        );

        final updatedSubmissions = List<DutySubmission>.from(task.dutySubmissions)..add(newSubmission);

        final completions = Map<String, dynamic>.from(task.completions);
        completions[date] = {
          'status': TaskStatus.completed.name,
          'completedBy': childId,
          'completedAt': DateTime.now().toIso8601String(),
          if (note != null && note.isNotEmpty) 'note': note,
          if (proofImageUrl != null && proofImageUrl.isNotEmpty) 'proofImageUrl': proofImageUrl,
        };

        _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
          lastCompletedDate: date,
          completions: completions,
          dutySubmissions: updatedSubmissions,
        ));

        _tasksStreamController.add(List.from(_mockTasks));
      } else {
        throw const DatabaseFailure("Task not found");
      }
      return;
    }

    try {
      final taskRef = _firestore.collection('tasks').doc(taskId);
      final doc = await taskRef.get();
      if (!doc.exists) throw const DatabaseFailure("Task not found");
      final task = TaskModel.fromMap(doc.data()!, doc.id);

      final newSubmission = DutySubmission(
        id: submissionId,
        taskId: taskId,
        childId: childId,
        date: date,
        completedAt: DateTime.now(),
        status: 'pending',
        note: note,
        proofImageUrl: proofImageUrl,
        points: task.points,
      );

      final updatedSubmissions = List<DutySubmission>.from(task.dutySubmissions)..add(newSubmission);

      final completions = Map<String, dynamic>.from(task.completions);
      completions[date] = {
        'status': TaskStatus.completed.name,
        'completedBy': childId,
        'completedAt': DateTime.now().toIso8601String(),
        if (note != null && note.isNotEmpty) 'note': note,
        if (proofImageUrl != null && proofImageUrl.isNotEmpty) 'proofImageUrl': proofImageUrl,
      };

      await taskRef.update({
        'dutySubmissions': updatedSubmissions.map((s) => s.toMap()).toList(),
        'completions': completions,
        'lastCompletedDate': date,
      });
    } catch (e) {
      throw DatabaseFailure("Failed to claim duty: $e");
    }
  }

  Stream<List<Map<String, dynamic>>> streamTaskTemplates(String familyId) async* {
    if (AppConfig.useMockData) {
      yield _mockTemplates;
      yield* _templatesStreamController.stream;
      return;
    }

    yield* _firestore
        .collection('families')
        .doc(familyId)
        .collection('task_templates')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList());
  }

  Future<void> createTaskTemplate(String familyId, Map<String, dynamic> template) async {
    if (AppConfig.useMockData) {
      final index = _mockTemplates.indexWhere((t) => t['id'] == template['id']);
      if (index != -1) {
        _mockTemplates[index] = template;
      } else {
        _mockTemplates.add(template);
      }
      _templatesStreamController.add(List.from(_mockTemplates));
      return;
    }

    try {
      final docId = template['id'] ?? Uuid().v4();
      await _firestore
          .collection('families')
          .doc(familyId)
          .collection('task_templates')
          .doc(docId)
          .set(template);
    } catch (e) {
      throw DatabaseFailure("Failed to create task template: $e");
    }
  }

  Future<void> deleteTaskTemplate(String familyId, String templateId) async {
    if (AppConfig.useMockData) {
      _mockTemplates.removeWhere((t) => t['id'] == templateId);
      _templatesStreamController.add(List.from(_mockTemplates));
      return;
    }

    try {
      await _firestore
          .collection('families')
          .doc(familyId)
          .collection('task_templates')
          .doc(templateId)
          .delete();
    } catch (e) {
      throw DatabaseFailure("Failed to delete task template: $e");
    }
  }

  Future<void> unlockStreakTheme(String childId, String themeId, int cost) async {
    if (AppConfig.useMockData) {
      AuthService.mockUnlockStreakTheme(childId, themeId, cost);
      return;
    }

    try {
      final userRef = _firestore.collection('users').doc(childId);
      final userDoc = await userRef.get();
      if (!userDoc.exists) {
        throw const DatabaseFailure("Child user not found");
      }
      final data = userDoc.data()!;
      final points = ((data['points'] ?? 0) as num).toInt();
      if (points < cost) {
        throw const DatabaseFailure("Nedostatok bodov!");
      }
      
      final unlockedList = List<String>.from(data['unlockedStreakThemes'] as List? ?? ['flame']);
      if (!unlockedList.contains(themeId)) {
        unlockedList.add(themeId);
      }

      await userRef.update({
        'points': FieldValue.increment(-cost),
        'activeStreakTheme': themeId,
        'unlockedStreakThemes': unlockedList,
      });
    } catch (e) {
      throw DatabaseFailure("Failed to unlock streak theme: $e");
    }
  }

  Future<void> setActiveStreakTheme(String childId, String themeId) async {
    if (AppConfig.useMockData) {
      AuthService.mockSetActiveStreakTheme(childId, themeId);
      return;
    }

    try {
      await _firestore.collection('users').doc(childId).update({
        'activeStreakTheme': themeId,
      });
    } catch (e) {
      throw DatabaseFailure("Failed to set active streak theme: $e");
    }
  }

  Future<void> penalizePriorityTask({
    required String taskId,
    required String childId,
    required int pointsToDeduct,
    String? dateStr,
  }) async {
    final date = dateStr ?? getTodayDateString();

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final index = _mockTasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final task = _mockTasks[index];
        final completions = Map<String, dynamic>.from(task.completions);
        final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
        dateComp['status'] = TaskStatus.rejected.name;
        dateComp['penalizedAt'] = DateTime.now().toIso8601String();
        completions[date] = dateComp;

        _mockTasks[index] = TaskModel.fromEntity(task.copyWith(
          status: task.scheduleType == 'oneTime' ? TaskStatus.rejected : task.status,
          completions: completions,
        ));

        // Deduct points from child
        AuthService.mockUpdateChildPoints(childId, -pointsToDeduct);
        _tasksStreamController.add(List.from(_mockTasks));

        // Send notification to child
        NotificationService().triggerNotification(
          title: "⚠️ Prišiel/la si o $pointsToDeduct b!",
          body: "Nesplnil/a si prioritnú úlohu '${task.title}'. Body boli odrátané.",
          recipientId: childId,
        );
      }
      return;
    }

    try {
      final taskRef = _firestore.collection('tasks').doc(taskId);
      final taskDoc = await taskRef.get();
      if (!taskDoc.exists) throw const DatabaseFailure("Task not found");
      final task = TaskModel.fromMap(taskDoc.data()!, taskDoc.id);

      final batch = _firestore.batch();
      if (task.scheduleType != 'oneTime') {
        final completions = Map<String, dynamic>.from(task.completions);
        final dateComp = Map<String, dynamic>.from(completions[date] ?? {});
        dateComp['status'] = TaskStatus.rejected.name;
        dateComp['penalizedAt'] = DateTime.now().toIso8601String();
        completions[date] = dateComp;

        batch.update(taskRef, {'completions': completions});
      } else {
        batch.update(taskRef, {'status': TaskStatus.rejected.name});
      }

      // Deduct points from child in Firestore
      final userRef = _firestore.collection('users').doc(childId);
      batch.update(userRef, {
        'points': FieldValue.increment(-pointsToDeduct),
      });

      await batch.commit();

      // Trigger notification
      NotificationService().triggerNotification(
        title: "⚠️ Prišiel/la si o $pointsToDeduct b!",
        body: "Nesplnil/a si prioritnú úlohu '${task.title}'. Body boli odrátané.",
        recipientId: childId,
      );
    } catch (e) {
      throw DatabaseFailure("Failed to penalize priority task: $e");
    }
  }
}
