import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_tasks_kids/features/auth/data/models/family_model.dart';
import 'package:split_tasks_kids/features/auth/domain/entities/family_entity.dart';

void main() {
  group('FamilyModel Mapping Tests', () {
    test('should map from Firestore Map correctly with Timestamp (default dayMode)', () {
      // Arrange
      final now = DateTime.now();
      final Map<String, Object?> map = {
        'name': 'Ďurčekovci',
        'code': 'DURC9X',
        'createdBy': 'parent_uid_123',
        'createdAt': Timestamp.fromDate(now),
      };

      // Act
      final model = FamilyModel.fromMap(map, 'family_id_123');

      // Assert
      expect(model.id, 'family_id_123');
      expect(model.name, 'Ďurčekovci');
      expect(model.code, 'DURC9X');
      expect(model.createdBy, 'parent_uid_123');
      expect(model.createdAt, now);
      expect(model.dayMode, 'school');
    });

    test('should map from Firestore Map correctly with vacation dayMode', () {
      // Arrange
      final now = DateTime.now();
      final Map<String, Object?> map = {
        'name': 'Ďurčekovci',
        'code': 'DURC9X',
        'createdBy': 'parent_uid_123',
        'createdAt': Timestamp.fromDate(now),
        'dayMode': 'vacation',
      };

      // Act
      final model = FamilyModel.fromMap(map, 'family_id_123');

      // Assert
      expect(model.dayMode, 'vacation');
    });

    test('should map from Map correctly with ISO 8601 String date (Mock Mode)', () {
      // Arrange
      final now = DateTime.parse('2026-06-07T20:17:19.000Z');
      final Map<String, Object?> map = {
        'name': 'Mock Family',
        'code': 'MOCK12',
        'createdBy': 'mock_parent_123',
        'createdAt': '2026-06-07T20:17:19.000Z',
        'dayMode': 'vacation',
      };

      // Act
      final model = FamilyModel.fromMap(map, 'family_mock_id');

      // Assert
      expect(model.id, 'family_mock_id');
      expect(model.name, 'Mock Family');
      expect(model.code, 'MOCK12');
      expect(model.createdBy, 'mock_parent_123');
      expect(model.createdAt, now);
      expect(model.dayMode, 'vacation');
    });

    test('should map toMap correctly', () {
      // Arrange
      final now = DateTime.now();
      final model = FamilyModel(
        id: 'family_123',
        name: 'Ďurčekovci',
        code: 'DURC9X',
        createdBy: 'parent_uid_123',
        createdAt: now,
        dayMode: 'vacation',
      );

      // Act
      final result = model.toMap();

      // Assert
      expect(result['name'], 'Ďurčekovci');
      expect(result['code'], 'DURC9X');
      expect(result['createdBy'], 'parent_uid_123');
      expect(result['createdAt'], isA<Timestamp>());
      expect((result['createdAt'] as Timestamp).toDate(), now);
      expect(result['dayMode'], 'vacation');
    });

    test('should map fromEntity correctly', () {
      // Arrange
      final now = DateTime.now();
      final entity = FamilyEntity(
        id: 'entity_id',
        name: 'Entity Family',
        code: 'ENT123',
        createdBy: 'creator_id',
        createdAt: now,
        dayMode: 'vacation',
      );

      // Act
      final model = FamilyModel.fromEntity(entity);

      // Assert
      expect(model.id, 'entity_id');
      expect(model.name, 'Entity Family');
      expect(model.code, 'ENT123');
      expect(model.createdBy, 'creator_id');
      expect(model.createdAt, now);
      expect(model.dayMode, 'vacation');
    });
  });
}
