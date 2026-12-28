import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/book_entity.dart';

class BookModel extends BookEntity {
  const BookModel({
    required super.id,
    required super.familyId,
    required super.childId,
    required super.title,
    required super.author,
    required super.notes,
    super.isRequired,
    required super.createdAt,
    super.totalPages,
    super.currentPage,
    super.isFinished,
    super.summaryRequested,
    super.summaryRequestPrompt,
    super.readingLogs,
    super.isApproved,
  });

  static DateTime _parseDateTime(Object? val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    if (val is DateTime) return val;
    return DateTime.now();
  }

  factory BookModel.fromMap(Map<String, Object?> map, String documentId) {
    final rawLogs = map['readingLogs'] as List<dynamic>? ?? const [];
    final logs = rawLogs
        .whereType<Map>()
        .map((e) => ReadingLogEntry.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return BookModel(
      id: documentId,
      familyId: (map['familyId'] ?? '') as String,
      childId: (map['childId'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      author: (map['author'] ?? '') as String,
      notes: (map['notes'] ?? '') as String,
      isRequired: (map['isRequired'] ?? false) as bool,
      createdAt: _parseDateTime(map['createdAt']),
      totalPages: (map['totalPages'] as num? ?? 0).toInt(),
      currentPage: (map['currentPage'] as num? ?? 0).toInt(),
      isFinished: (map['isFinished'] ?? false) as bool,
      summaryRequested: (map['summaryRequested'] ?? false) as bool,
      summaryRequestPrompt: map['summaryRequestPrompt'] as String?,
      readingLogs: logs,
      isApproved: (map['isApproved'] ?? true) as bool,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'familyId': familyId,
      'childId': childId,
      'title': title,
      'author': author,
      'notes': notes,
      'isRequired': isRequired,
      'createdAt': Timestamp.fromDate(createdAt),
      'totalPages': totalPages,
      'currentPage': currentPage,
      'isFinished': isFinished,
      'summaryRequested': summaryRequested,
      'summaryRequestPrompt': summaryRequestPrompt,
      'readingLogs': readingLogs.map((l) => l.toMap()).toList(),
      'isApproved': isApproved,
    };
  }

  Map<String, Object?> toMockMap() {
    return {
      'familyId': familyId,
      'childId': childId,
      'title': title,
      'author': author,
      'notes': notes,
      'isRequired': isRequired,
      'createdAt': createdAt.toIso8601String(),
      'totalPages': totalPages,
      'currentPage': currentPage,
      'isFinished': isFinished,
      'summaryRequested': summaryRequested,
      'summaryRequestPrompt': summaryRequestPrompt,
      'readingLogs': readingLogs.map((l) => l.toMap()).toList(),
      'isApproved': isApproved,
    };
  }

  factory BookModel.fromEntity(BookEntity entity) {
    return BookModel(
      id: entity.id,
      familyId: entity.familyId,
      childId: entity.childId,
      title: entity.title,
      author: entity.author,
      notes: entity.notes,
      isRequired: entity.isRequired,
      createdAt: entity.createdAt,
      totalPages: entity.totalPages,
      currentPage: entity.currentPage,
      isFinished: entity.isFinished,
      summaryRequested: entity.summaryRequested,
      summaryRequestPrompt: entity.summaryRequestPrompt,
      readingLogs: entity.readingLogs,
      isApproved: entity.isApproved,
    );
  }
}
