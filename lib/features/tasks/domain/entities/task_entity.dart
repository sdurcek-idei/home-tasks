enum TaskStatus {
  pending,   // Assigned, child needs to complete
  completed, // Completed by child, waiting for parent approval
  approved,  // Approved by parent, child rewarded points
  rejected,  // Rejected by parent or penalized
}

class SubTask {
  final String id;
  final String title;
  final bool isCompleted;

  const SubTask({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  SubTask copyWith({
    String? id,
    String? title,
    bool? isCompleted,
  }) {
    return SubTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
    };
  }

  factory SubTask.fromMap(Map<String, dynamic> map) {
    return SubTask(
      id: (map['id'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      isCompleted: (map['isCompleted'] ?? false) as bool,
    );
  }
}

class DutySubmission {
  final String id;
  final String taskId;
  final String childId;
  final String date;
  final DateTime completedAt;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime? approvedAt;
  final String? note;
  final String? proofImageUrl;
  final int points;

  const DutySubmission({
    required this.id,
    required this.taskId,
    required this.childId,
    required this.date,
    required this.completedAt,
    this.status = 'pending',
    this.approvedAt,
    this.note,
    this.proofImageUrl,
    required this.points,
  });

  DutySubmission copyWith({
    String? id,
    String? taskId,
    String? childId,
    String? date,
    DateTime? completedAt,
    String? status,
    DateTime? approvedAt,
    String? note,
    String? proofImageUrl,
    int? points,
  }) {
    return DutySubmission(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      childId: childId ?? this.childId,
      date: date ?? this.date,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      approvedAt: approvedAt ?? this.approvedAt,
      note: note ?? this.note,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      points: points ?? this.points,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'taskId': taskId,
      'childId': childId,
      'date': date,
      'completedAt': completedAt.toIso8601String(),
      'status': status,
      'approvedAt': approvedAt?.toIso8601String(),
      'note': note,
      'proofImageUrl': proofImageUrl,
      'points': points,
    };
  }

  factory DutySubmission.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return DutySubmission(
      id: (map['id'] ?? '') as String,
      taskId: (map['taskId'] ?? '') as String,
      childId: (map['childId'] ?? map['completedBy'] ?? '') as String,
      date: (map['date'] ?? '') as String,
      completedAt: parseDate(map['completedAt']),
      status: (map['status'] ?? 'pending') as String,
      approvedAt: map['approvedAt'] != null ? parseDate(map['approvedAt']) : null,
      note: map['note'] as String?,
      proofImageUrl: map['proofImageUrl'] as String?,
      points: (map['points'] as num? ?? 0).toInt(),
    );
  }
}

class TaskEntity {
  final String id;
  final String title;
  final String description;
  final int points;
  final TaskStatus status;
  final String assignedTo; // Child UID
  final String createdBy;  // Parent UID
  final String? familyId;  // Family UID
  final DateTime? dueDate;
  final DateTime? completedAt;
  final DateTime? approvedAt;
  final bool requiresPhotoProof;
  final String? proofImageUrl;
  final String scheduleType; // 'oneTime', 'schoolDay', 'vacation', 'everyday', 'specificDays'
  final String? lastCompletedDate; // 'YYYY-MM-DD'
  final String? lastApprovedDate;  // 'YYYY-MM-DD'
  final List<SubTask> subTasks;
  final List<int> scheduleDays; // days of week (1 = Mon, 7 = Sun)
  final bool isMandatory;
  final String taskType; // 'chore' or 'duty'
  final String timeOfDay; // 'any', 'morning', 'noon', 'afternoon'
  final String priority;  // 'low', 'medium', 'high'
  final String iconKey;   // 'vacuum', 'book', 'dishwasher', 'bed', etc.
  final List<String> excludedDates;
  final Map<String, dynamic> completions;
  final List<DutySubmission> dutySubmissions;

  const TaskEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.points,
    required this.status,
    required this.assignedTo,
    required this.createdBy,
    this.familyId,
    this.dueDate,
    this.completedAt,
    this.approvedAt,
    this.requiresPhotoProof = false,
    this.proofImageUrl,
    this.scheduleType = 'oneTime',
    this.lastCompletedDate,
    this.lastApprovedDate,
    this.subTasks = const [],
    this.scheduleDays = const [],
    this.isMandatory = true,
    this.taskType = 'chore',
    this.timeOfDay = 'any',
    this.priority = 'medium',
    this.iconKey = 'default',
    this.excludedDates = const [],
    this.completions = const {},
    this.dutySubmissions = const [],
  });

  List<DutySubmission> getDutySubmissionsForDate(String dateString) {
    final list = dutySubmissions.where((s) => s.date == dateString).toList();
    if (list.isNotEmpty) return list;

    // Fallback logic for legacy single completions map entry
    final comp = completions[dateString];
    if (comp != null && comp['completedBy'] != null) {
      final statusStr = comp['status'] as String? ?? 'pending';
      return [
        DutySubmission(
          id: "${dateString}_${comp['completedBy']}",
          taskId: id,
          childId: comp['completedBy'] as String,
          date: dateString,
          completedAt: getCompletedAtForDate(dateString) ?? DateTime.now(),
          status: statusStr,
          approvedAt: approvedAt,
          note: comp['note'] as String?,
          proofImageUrl: comp['proofImageUrl'] as String?,
          points: points,
        ),
      ];
    }
    return [];
  }

  List<DutySubmission> getPendingDutySubmissions() {
    return dutySubmissions.where((s) => s.status == 'pending').toList();
  }

  TaskStatus getStatusForDate(String dateString) {
    if (scheduleType == 'oneTime') {
      return status;
    }
    final comp = completions[dateString];
    if (comp != null) {
      final statusStr = comp['status'] as String?;
      if (statusStr == 'approved') return TaskStatus.approved;
      if (statusStr == 'completed') return TaskStatus.completed;
      if (statusStr == 'rejected') return TaskStatus.rejected;
      if (statusStr == 'pending') return TaskStatus.pending;
    }
    if (lastCompletedDate == dateString) {
      if (lastApprovedDate == dateString) {
        return TaskStatus.approved;
      }
      return TaskStatus.completed;
    }
    return TaskStatus.pending;
  }

  String? getProofImageUrlForDate(String dateString) {
    if (scheduleType == 'oneTime') {
      return proofImageUrl;
    }
    final comp = completions[dateString];
    if (comp != null) {
      return comp['proofImageUrl'] as String?;
    }
    if (lastCompletedDate == dateString) {
      return proofImageUrl;
    }
    return null;
  }

  DateTime? getCompletedAtForDate(String dateString) {
    if (scheduleType == 'oneTime') {
      return completedAt;
    }
    final comp = completions[dateString];
    if (comp != null && comp['completedAt'] != null) {
      return DateTime.tryParse(comp['completedAt'] as String);
    }
    return null;
  }

  String? getCompletedByForDate(String dateString) {
    final comp = completions[dateString];
    if (comp != null && comp['completedBy'] != null) {
      return comp['completedBy'] as String;
    }
    return assignedTo.isNotEmpty && assignedTo != 'all' ? assignedTo : null;
  }

  String? getNoteForDate(String dateString) {
    final comp = completions[dateString];
    if (comp != null && comp['note'] != null) {
      return comp['note'] as String;
    }
    return null;
  }

  List<SubTask> getSubTasksForDate(String dateString) {
    if (scheduleType == 'oneTime') {
      return subTasks;
    }
    final comp = completions[dateString];
    if (comp != null && comp['subTasks'] != null) {
      final list = comp['subTasks'] as List;
      return list.map((e) => SubTask.fromMap(Map<String, dynamic>.from(e))).toList();
    }
    return subTasks.map((s) => s.copyWith(isCompleted: false)).toList();
  }

  bool isActiveForMode(String dayMode) {
    return isActiveForDate(DateTime.now(), dayMode);
  }

  bool isActiveForDate(DateTime date, String dayMode) {
    if (dayMode == 'baby') return false;
    final dateStr = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    if (excludedDates.contains(dateStr)) return false;

    if (dayMode == 'sick') {
      return scheduleType == 'oneTime';
    }
    if (scheduleType == 'oneTime') {
      if (dueDate == null) return true;
      final isSameDay = dueDate!.year == date.year &&
          dueDate!.month == date.month &&
          dueDate!.day == date.day;
      if (isSameDay) return true;

      final today = DateTime.now();
      final isCheckingToday = date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
      
      if (isCheckingToday) {
        final isOverdue = dueDate!.isBefore(DateTime(today.year, today.month, today.day));
        final isNotApproved = status != TaskStatus.approved && lastApprovedDate == null;
        if (isOverdue && isNotApproved) return true;
      }
      return false;
    }
    if (scheduleType == 'specificDays') {
      return scheduleDays.contains(date.weekday);
    }
    if (scheduleType == 'everyday') return true;
    if ((dayMode == 'school' || dayMode == 'kindergarten') && scheduleType == 'schoolDay') return true;
    if (dayMode == 'vacation' && scheduleType == 'vacation') return true;
    return false;
  }

  TaskEntity copyWith({
    String? id,
    String? title,
    String? description,
    int? points,
    TaskStatus? status,
    String? assignedTo,
    String? createdBy,
    String? familyId,
    DateTime? dueDate,
    DateTime? completedAt,
    DateTime? approvedAt,
    bool? requiresPhotoProof,
    String? proofImageUrl,
    String? scheduleType,
    String? lastCompletedDate,
    String? lastApprovedDate,
    List<SubTask>? subTasks,
    List<int>? scheduleDays,
    bool? isMandatory,
    String? taskType,
    String? timeOfDay,
    String? priority,
    String? iconKey,
    List<String>? excludedDates,
    Map<String, dynamic>? completions,
    List<DutySubmission>? dutySubmissions,
  }) {
    return TaskEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      points: points ?? this.points,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      createdBy: createdBy ?? this.createdBy,
      familyId: familyId ?? this.familyId,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      approvedAt: approvedAt ?? this.approvedAt,
      requiresPhotoProof: requiresPhotoProof ?? this.requiresPhotoProof,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      scheduleType: scheduleType ?? this.scheduleType,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      lastApprovedDate: lastApprovedDate ?? this.lastApprovedDate,
      subTasks: subTasks ?? this.subTasks,
      scheduleDays: scheduleDays ?? this.scheduleDays,
      isMandatory: isMandatory ?? this.isMandatory,
      taskType: taskType ?? this.taskType,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      priority: priority ?? this.priority,
      iconKey: iconKey ?? this.iconKey,
      excludedDates: excludedDates ?? this.excludedDates,
      completions: completions ?? this.completions,
      dutySubmissions: dutySubmissions ?? this.dutySubmissions,
    );
  }
}
