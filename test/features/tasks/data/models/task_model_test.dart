import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_tasks_kids/features/tasks/data/models/task_model.dart';
import 'package:split_tasks_kids/features/tasks/domain/entities/task_entity.dart';

void main() {
  group('TaskModel Mapping Tests', () {
    test('should map from Map with Timestamp dates correctly', () {
      // Arrange
      final now = DateTime.now();
      final Map<String, Object?> map = {
        'title': 'Chore Name',
        'description': 'Description text',
        'points': 25,
        'status': 'completed',
        'assignedTo': 'kid_abc',
        'createdBy': 'parent_xyz',
        'familyId': 'family_123',
        'dueDate': Timestamp.fromDate(now),
        'completedAt': Timestamp.fromDate(now),
        'approvedAt': null,
        'requiresPhotoProof': true,
        'proofImageUrl': 'https://example.com/proof.jpg',
      };

      // Act
      final model = TaskModel.fromMap(map, 'task_id_123');

      // Assert
      expect(model.id, 'task_id_123');
      expect(model.title, 'Chore Name');
      expect(model.description, 'Description text');
      expect(model.points, 25);
      expect(model.status, TaskStatus.completed);
      expect(model.assignedTo, 'kid_abc');
      expect(model.createdBy, 'parent_xyz');
      expect(model.familyId, 'family_123');
      expect(model.dueDate!.millisecondsSinceEpoch, now.millisecondsSinceEpoch);
      expect(model.completedAt!.millisecondsSinceEpoch, now.millisecondsSinceEpoch);
      expect(model.approvedAt, isNull);
      expect(model.requiresPhotoProof, true);
      expect(model.proofImageUrl, 'https://example.com/proof.jpg');
      expect(model.scheduleType, 'oneTime');
      expect(model.lastCompletedDate, isNull);
      expect(model.lastApprovedDate, isNull);
    });

    test('should map from Map with ISO 8601 String dates and explicit schedules correctly', () {
      // Arrange
      final dateString = '2026-06-07T12:00:00.000';
      final Map<String, Object?> map = {
        'title': 'Mock Chore',
        'description': 'Mock Description',
        'points': 15,
        'status': 'approved',
        'assignedTo': 'kid_mock',
        'createdBy': 'parent_mock',
        'familyId': 'family_123',
        'dueDate': dateString,
        'completedAt': dateString,
        'approvedAt': dateString,
        'requiresPhotoProof': false,
        'proofImageUrl': null,
        'scheduleType': 'schoolDay',
        'lastCompletedDate': '2026-06-07',
        'lastApprovedDate': '2026-06-07',
      };

      // Act
      final model = TaskModel.fromMap(map, 'task_mock_123');

      // Assert
      expect(model.id, 'task_mock_123');
      expect(model.status, TaskStatus.approved);
      expect(model.familyId, 'family_123');
      expect(model.dueDate, DateTime.parse(dateString));
      expect(model.completedAt, DateTime.parse(dateString));
      expect(model.approvedAt, DateTime.parse(dateString));
      expect(model.requiresPhotoProof, false);
      expect(model.proofImageUrl, isNull);
      expect(model.scheduleType, 'schoolDay');
      expect(model.lastCompletedDate, '2026-06-07');
      expect(model.lastApprovedDate, '2026-06-07');
    });

    test('should map toMap correctly containing Timestamps', () {
      // Arrange
      final date = DateTime.parse('2026-06-07T12:00:00.000');
      final model = TaskModel(
        id: 'task_id_123',
        title: 'Task Title',
        description: 'Task Description',
        points: 50,
        status: TaskStatus.pending,
        assignedTo: 'kid_123',
        createdBy: 'parent_123',
        familyId: 'family_123',
        dueDate: date,
        requiresPhotoProof: true,
        proofImageUrl: 'https://example.com/proof.jpg',
        scheduleType: 'vacation',
        lastCompletedDate: '2026-06-07',
        lastApprovedDate: '2026-06-07',
      );

      // Act
      final result = model.toMap();

      // Assert
      expect(result['title'], 'Task Title');
      expect(result['description'], 'Task Description');
      expect(result['points'], 50);
      expect(result['status'], 'pending');
      expect(result['assignedTo'], 'kid_123');
      expect(result['createdBy'], 'parent_123');
      expect(result['familyId'], 'family_123');
      expect(result['dueDate'], isA<Timestamp>());
      expect((result['dueDate'] as Timestamp).toDate(), date);
      expect(result['requiresPhotoProof'], true);
      expect(result['proofImageUrl'], 'https://example.com/proof.jpg');
      expect(result['scheduleType'], 'vacation');
      expect(result['lastCompletedDate'], '2026-06-07');
      expect(result['lastApprovedDate'], '2026-06-07');
    });

    test('should map toMockMap correctly containing ISO Strings', () {
      // Arrange
      final date = DateTime.parse('2026-06-07T12:00:00.000');
      final model = TaskModel(
        id: 'task_id_123',
        title: 'Task Title',
        description: 'Task Description',
        points: 50,
        status: TaskStatus.pending,
        assignedTo: 'kid_123',
        createdBy: 'parent_123',
        familyId: 'family_123',
        dueDate: date,
        requiresPhotoProof: true,
        proofImageUrl: 'https://example.com/proof.jpg',
        scheduleType: 'everyday',
        lastCompletedDate: '2026-06-07',
        lastApprovedDate: null,
      );

      // Act
      final result = model.toMockMap();

      // Assert
      expect(result['dueDate'], date.toIso8601String());
      expect(result['familyId'], 'family_123');
      expect(result['requiresPhotoProof'], true);
      expect(result['proofImageUrl'], 'https://example.com/proof.jpg');
      expect(result['scheduleType'], 'everyday');
      expect(result['lastCompletedDate'], '2026-06-07');
      expect(result['lastApprovedDate'], isNull);
    });
  });

  group('TaskEntity Daily Logic Tests', () {
    test('getStatusForDate should return status directly for oneTime tasks', () {
      const task = TaskEntity(
        id: 't1',
        title: 'Title',
        description: 'Desc',
        points: 10,
        status: TaskStatus.completed,
        assignedTo: 'kid',
        createdBy: 'parent',
        scheduleType: 'oneTime',
      );

      expect(task.getStatusForDate('2026-06-07'), TaskStatus.completed);
    });

    test('getStatusForDate should dynamically compute status for recurring tasks', () {
      const task = TaskEntity(
        id: 't2',
        title: 'Title',
        description: 'Desc',
        points: 10,
        status: TaskStatus.pending,
        assignedTo: 'kid',
        createdBy: 'parent',
        scheduleType: 'everyday',
        lastCompletedDate: '2026-06-07',
        lastApprovedDate: null,
      );

      // Same day completed, waiting approval
      expect(task.getStatusForDate('2026-06-07'), TaskStatus.completed);
      // Different day, resets to pending
      expect(task.getStatusForDate('2026-06-08'), TaskStatus.pending);

      final approvedTask = task.copyWith(lastApprovedDate: '2026-06-07');
      // Same day approved
      expect(approvedTask.getStatusForDate('2026-06-07'), TaskStatus.approved);
      // Different day resets to pending
      expect(approvedTask.getStatusForDate('2026-06-08'), TaskStatus.pending);
    });

    test('isActiveForMode should filter based on scheduleType and dayMode', () {
      const oneTime = TaskEntity(id: 't1', title: 'T', description: 'D', points: 10, status: TaskStatus.pending, assignedTo: 'k', createdBy: 'p', scheduleType: 'oneTime');
      const everyday = TaskEntity(id: 't2', title: 'T', description: 'D', points: 10, status: TaskStatus.pending, assignedTo: 'k', createdBy: 'p', scheduleType: 'everyday');
      const school = TaskEntity(id: 't3', title: 'T', description: 'D', points: 10, status: TaskStatus.pending, assignedTo: 'k', createdBy: 'p', scheduleType: 'schoolDay');
      const vacation = TaskEntity(id: 't4', title: 'T', description: 'D', points: 10, status: TaskStatus.pending, assignedTo: 'k', createdBy: 'p', scheduleType: 'vacation');

      // Test active states in School Mode
      expect(oneTime.isActiveForMode('school'), isTrue);
      expect(everyday.isActiveForMode('school'), isTrue);
      expect(school.isActiveForMode('school'), isTrue);
      expect(vacation.isActiveForMode('school'), isFalse);

      // Test active states in Vacation Mode
      expect(oneTime.isActiveForMode('vacation'), isTrue);
      expect(everyday.isActiveForMode('vacation'), isTrue);
      expect(school.isActiveForMode('vacation'), isFalse);
      expect(vacation.isActiveForMode('vacation'), isTrue);
    });

    test('should resolve completions map for status, photos, and subtasks on specific dates', () {
      final task = TaskModel(
        id: 't1',
        title: 'Daily Task',
        description: 'Do it',
        points: 10,
        status: TaskStatus.pending,
        assignedTo: 'kid',
        createdBy: 'parent',
        scheduleType: 'everyday',
        completions: const {
          '2026-08-01': {
            'status': 'completed',
            'proofImageUrl': 'http://image1.jpg',
            'completedAt': '2026-08-01T12:00:00Z',
          },
          '2026-08-02': {
            'status': 'approved',
            'proofImageUrl': 'http://image2.jpg',
            'completedAt': '2026-08-02T12:00:00Z',
            'subTasks': [
              {'id': 's1', 'title': 'Sub 1', 'isCompleted': true}
            ]
          }
        }
      );

      // Verify date-specific status resolving
      expect(task.getStatusForDate('2026-08-01'), TaskStatus.completed);
      expect(task.getStatusForDate('2026-08-02'), TaskStatus.approved);
      expect(task.getStatusForDate('2026-08-03'), TaskStatus.pending);

      // Verify date-specific photo URL resolving
      expect(task.getProofImageUrlForDate('2026-08-01'), 'http://image1.jpg');
      expect(task.getProofImageUrlForDate('2026-08-02'), 'http://image2.jpg');
      expect(task.getProofImageUrlForDate('2026-08-03'), isNull);

      // Verify date-specific completedAt resolving
      expect(task.getCompletedAtForDate('2026-08-01'), DateTime.parse('2026-08-01T12:00:00Z'));

      // Verify date-specific subtasks resolving
      final subTasks02 = task.getSubTasksForDate('2026-08-02');
      expect(subTasks02.length, 1);
      expect(subTasks02[0].isCompleted, isTrue);
    });
  });
}
