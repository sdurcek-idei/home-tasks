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
  });

  static DateTime _parseDateTime(Object? val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.parse(val);
    if (val is DateTime) return val;
    return DateTime.now();
  }

  factory BookModel.fromMap(Map<String, Object?> map, String documentId) {
    return BookModel(
      id: documentId,
      familyId: (map['familyId'] ?? '') as String,
      childId: (map['childId'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      author: (map['author'] ?? '') as String,
      notes: (map['notes'] ?? '') as String,
      isRequired: (map['isRequired'] ?? false) as bool,
      createdAt: _parseDateTime(map['createdAt']),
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
    );
  }
}
