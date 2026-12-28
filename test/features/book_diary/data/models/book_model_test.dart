import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_tasks_kids/features/book_diary/data/models/book_model.dart';
import 'package:split_tasks_kids/features/book_diary/domain/entities/book_entity.dart';

void main() {
  group('BookModel Mapping Tests', () {
    test('should map from Map with Timestamp date correctly', () {
      // Arrange
      final now = DateTime.now();
      final Map<String, Object?> map = {
        'familyId': 'family_123',
        'childId': 'child_abc',
        'title': 'Test Book',
        'author': 'Test Author',
        'notes': 'Test notes content',
        'isRequired': true,
        'createdAt': Timestamp.fromDate(now),
      };

      // Act
      final model = BookModel.fromMap(map, 'book_id_123');

      // Assert
      expect(model.id, 'book_id_123');
      expect(model.familyId, 'family_123');
      expect(model.childId, 'child_abc');
      expect(model.title, 'Test Book');
      expect(model.author, 'Test Author');
      expect(model.notes, 'Test notes content');
      expect(model.isRequired, true);
      expect(model.createdAt.millisecondsSinceEpoch, now.millisecondsSinceEpoch);
    });

    test('should map from Map with ISO 8601 String date correctly', () {
      // Arrange
      final dateString = '2026-06-07T12:00:00.000';
      final Map<String, Object?> map = {
        'familyId': 'family_456',
        'childId': 'child_xyz',
        'title': 'Mock Book',
        'author': 'Mock Author',
        'notes': 'Mock notes content',
        'isRequired': false,
        'createdAt': dateString,
      };

      // Act
      final model = BookModel.fromMap(map, 'book_mock_123');

      // Assert
      expect(model.id, 'book_mock_123');
      expect(model.isRequired, false);
      expect(model.createdAt, DateTime.parse(dateString));
    });

    test('should map toMap correctly containing Timestamps', () {
      // Arrange
      final date = DateTime.parse('2026-06-07T12:00:00.000');
      final model = BookModel(
        id: 'book_id_123',
        familyId: 'family_123',
        childId: 'child_123',
        title: 'Book Title',
        author: 'Book Author',
        notes: 'Book Notes',
        isRequired: true,
        createdAt: date,
      );

      // Act
      final result = model.toMap();

      // Assert
      expect(result['familyId'], 'family_123');
      expect(result['childId'], 'child_123');
      expect(result['title'], 'Book Title');
      expect(result['author'], 'Book Author');
      expect(result['notes'], 'Book Notes');
      expect(result['isRequired'], true);
      expect(result['createdAt'], isA<Timestamp>());
      expect((result['createdAt'] as Timestamp).toDate(), date);
    });

    test('should map toMockMap correctly containing ISO Strings', () {
      // Arrange
      final date = DateTime.parse('2026-06-07T12:00:00.000');
      final model = BookModel(
        id: 'book_id_123',
        familyId: 'family_123',
        childId: 'child_123',
        title: 'Book Title',
        author: 'Book Author',
        notes: 'Book Notes',
        isRequired: false,
        createdAt: date,
      );

      // Act
      final result = model.toMockMap();

      // Assert
      expect(result['familyId'], 'family_123');
      expect(result['childId'], 'child_123');
      expect(result['title'], 'Book Title');
      expect(result['author'], 'Book Author');
      expect(result['notes'], 'Book Notes');
      expect(result['isRequired'], false);
      expect(result['createdAt'], date.toIso8601String());
    });

    test('should map fromEntity correctly', () {
      // Arrange
      final date = DateTime.now();
      final entity = BookEntity(
        id: 'entity_id',
        familyId: 'fam_id',
        childId: 'ch_id',
        title: 'Title',
        author: 'Author',
        notes: 'Notes',
        isRequired: true,
        createdAt: date,
      );

      // Act
      final model = BookModel.fromEntity(entity);

      // Assert
      expect(model.id, 'entity_id');
      expect(model.familyId, 'fam_id');
      expect(model.childId, 'ch_id');
      expect(model.title, 'Title');
      expect(model.author, 'Author');
      expect(model.notes, 'Notes');
      expect(model.isRequired, true);
      expect(model.createdAt, date);
    });
  });
}
