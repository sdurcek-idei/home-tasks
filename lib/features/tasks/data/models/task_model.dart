import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/task_entity.dart';

class TaskModel extends TaskEntity {
  const TaskModel({
    required super.id,
    required super.title,
    required super.description,
    required super.points,
    required super.status,
    required super.assignedTo,
    required super.createdBy,
    super.familyId,
    super.dueDate,
    super.completedAt,
    super.approvedAt,
    super.requiresPhotoProof,
    super.proofImageUrl,
    super.scheduleType,
    super.lastCompletedDate,
    super.lastApprovedDate,
    super.subTasks,
    super.scheduleDays,
    super.isMandatory,
    super.taskType,
    super.timeOfDay = 'any',
    super.priority = 'medium',
    super.iconKey = 'default',
    super.excludedDates = const [],
    super.completions = const {},
    super.dutySubmissions = const [],
  });

  static DateTime? _parseDateTime(Object? val) {
    if (val == null) return null;
    if (val is Timestamp) {
      return val.toDate();
    }
    if (val is String) {
      return DateTime.tryParse(val);
    }
    if (val is DateTime) {
      return val;
    }
    return null;
  }

  factory TaskModel.fromMap(Map<String, Object?> map, String documentId) {
    final statusString = (map['status'] ?? 'pending') as String;
    TaskStatus taskStatus;
    switch (statusString) {
      case 'completed':
        taskStatus = TaskStatus.completed;
        break;
      case 'approved':
        taskStatus = TaskStatus.approved;
        break;
      case 'rejected':
        taskStatus = TaskStatus.rejected;
        break;
      case 'pending':
      default:
        taskStatus = TaskStatus.pending;
        break;
    }

    final subTasksList = (map['subTasks'] as List<dynamic>?)
        ?.map((e) => SubTask.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList() ?? const [];

    final daysList = (map['scheduleDays'] as List<dynamic>?)
        ?.map((e) => (e as num).toInt())
        .toList() ?? const [];

    final excludedList = (map['excludedDates'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList() ?? const [];

    final isMandatory = (map['isMandatory'] ?? true) as bool;
    final taskType = (map['taskType'] ?? 'chore') as String;
    final timeOfDay = (map['timeOfDay'] ?? 'any') as String;
    final priority = (map['priority'] ?? 'medium') as String;
    final iconKey = (map['iconKey'] ?? 'default') as String;
    final completionsMap = (map['completions'] as Map<dynamic, dynamic>?)
        ?.map((key, value) => MapEntry(key as String, value)) ?? const <String, dynamic>{};

    final dutySubmissionsList = (map['dutySubmissions'] as List<dynamic>?)
        ?.map((e) => DutySubmission.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList() ?? const [];

    return TaskModel(
      id: documentId,
      title: (map['title'] ?? '') as String,
      description: (map['description'] ?? '') as String,
      points: ((map['points'] ?? 0) as num).toInt(),
      status: taskStatus,
      assignedTo: (map['assignedTo'] ?? '') as String,
      createdBy: (map['createdBy'] ?? '') as String,
      familyId: map['familyId'] as String?,
      dueDate: _parseDateTime(map['dueDate']),
      completedAt: _parseDateTime(map['completedAt']),
      approvedAt: _parseDateTime(map['approvedAt']),
      requiresPhotoProof: (map['requiresPhotoProof'] ?? false) as bool,
      proofImageUrl: map['proofImageUrl'] as String?,
      scheduleType: (map['scheduleType'] ?? 'oneTime') as String,
      lastCompletedDate: map['lastCompletedDate'] as String?,
      lastApprovedDate: map['lastApprovedDate'] as String?,
      subTasks: subTasksList,
      scheduleDays: daysList,
      isMandatory: isMandatory,
      taskType: taskType,
      timeOfDay: timeOfDay,
      priority: priority,
      iconKey: iconKey,
      excludedDates: excludedList,
      completions: completionsMap,
      dutySubmissions: dutySubmissionsList,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'title': title,
      'description': description,
      'points': points,
      'status': status.name,
      'assignedTo': assignedTo,
      'createdBy': createdBy,
      'familyId': familyId,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'requiresPhotoProof': requiresPhotoProof,
      'proofImageUrl': proofImageUrl,
      'scheduleType': scheduleType,
      'lastCompletedDate': lastCompletedDate,
      'lastApprovedDate': lastApprovedDate,
      'subTasks': subTasks.map((e) => e.toMap()).toList(),
      'scheduleDays': scheduleDays,
      'isMandatory': isMandatory,
      'taskType': taskType,
      'timeOfDay': timeOfDay,
      'priority': priority,
      'iconKey': iconKey,
      'excludedDates': excludedDates,
      'completions': completions,
      'dutySubmissions': dutySubmissions.map((e) => e.toMap()).toList(),
    };
  }

  // Helper for mock databases which might use standard JSON strings/datetimes instead of Timestamps
  Map<String, Object?> toMockMap() {
    return {
      'title': title,
      'description': description,
      'points': points,
      'status': status.name,
      'assignedTo': assignedTo,
      'createdBy': createdBy,
      'familyId': familyId,
      'dueDate': dueDate?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'approvedAt': approvedAt?.toIso8601String(),
      'requiresPhotoProof': requiresPhotoProof,
      'proofImageUrl': proofImageUrl,
      'scheduleType': scheduleType,
      'lastCompletedDate': lastCompletedDate,
      'lastApprovedDate': lastApprovedDate,
      'subTasks': subTasks.map((e) => e.toMap()).toList(),
      'scheduleDays': scheduleDays,
      'isMandatory': isMandatory,
      'taskType': taskType,
      'timeOfDay': timeOfDay,
      'priority': priority,
      'iconKey': iconKey,
      'excludedDates': excludedDates,
      'completions': completions,
      'dutySubmissions': dutySubmissions.map((e) => e.toMap()).toList(),
    };
  }

  factory TaskModel.fromEntity(TaskEntity entity) {
    return TaskModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      points: entity.points,
      status: entity.status,
      assignedTo: entity.assignedTo,
      createdBy: entity.createdBy,
      familyId: entity.familyId,
      dueDate: entity.dueDate,
      completedAt: entity.completedAt,
      approvedAt: entity.approvedAt,
      requiresPhotoProof: entity.requiresPhotoProof,
      proofImageUrl: entity.proofImageUrl,
      scheduleType: entity.scheduleType,
      lastCompletedDate: entity.lastCompletedDate,
      lastApprovedDate: entity.lastApprovedDate,
      subTasks: entity.subTasks,
      scheduleDays: entity.scheduleDays,
      isMandatory: entity.isMandatory,
      taskType: entity.taskType,
      timeOfDay: entity.timeOfDay,
      priority: entity.priority,
      iconKey: entity.iconKey,
      excludedDates: entity.excludedDates,
      completions: entity.completions,
      dutySubmissions: entity.dutySubmissions,
    );
  }
}
