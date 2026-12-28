import 'package:cloud_firestore/cloud_firestore.dart';

class TextbookModel {
  final String id;
  final String title;
  final String subject;
  final int grade;
  final DateTime createdAt;
  final String? fileUrl;

  const TextbookModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.grade,
    required this.createdAt,
    this.fileUrl,
  });

  static DateTime _parseDateTime(Object? val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.parse(val);
    if (val is DateTime) return val;
    return DateTime.now();
  }

  factory TextbookModel.fromMap(Map<String, Object?> map, String documentId) {
    return TextbookModel(
      id: documentId,
      title: (map['title'] ?? '') as String,
      subject: (map['subject'] ?? '') as String,
      grade: (map['grade'] ?? 0) as int,
      createdAt: _parseDateTime(map['createdAt']),
      fileUrl: map['fileUrl'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'title': title,
      'subject': subject,
      'grade': grade,
      'createdAt': Timestamp.fromDate(createdAt),
      'fileUrl': fileUrl,
    };
  }

  Map<String, Object?> toMockMap() {
    return {
      'title': title,
      'subject': subject,
      'grade': grade,
      'createdAt': createdAt.toIso8601String(),
      'fileUrl': fileUrl,
    };
  }
}

class TextbookPageModel {
  final int pageNumber;
  final String chapter;
  final String concepts;
  final String imageUrl;

  const TextbookPageModel({
    required this.pageNumber,
    required this.chapter,
    required this.concepts,
    required this.imageUrl,
  });

  factory TextbookPageModel.fromMap(Map<String, Object?> map) {
    return TextbookPageModel(
      pageNumber: (map['pageNumber'] ?? 0) as int,
      chapter: (map['chapter'] ?? '') as String,
      concepts: (map['concepts'] ?? '') as String,
      imageUrl: (map['imageUrl'] ?? '') as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'pageNumber': pageNumber,
      'chapter': chapter,
      'concepts': concepts,
      'imageUrl': imageUrl,
    };
  }
}
