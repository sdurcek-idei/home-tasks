import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_tasks_kids/features/exercise/data/models/exercise_model.dart';
import 'package:split_tasks_kids/features/exercise/domain/entities/exercise_entity.dart';

void main() {
  group('ExerciseModel Mapping Tests', () {
    test('should map from Map with Timestamp correctly', () {
      final now = DateTime.now();
      final map = {
        'familyId': 'fam_123',
        'title': 'Plank Challenge ⏱️',
        'description': 'Hold plank position for 30 seconds.',
        'videoUrl': 'https://youtube.com/...',
        'points': 15,
        'createdAt': Timestamp.fromDate(now),
        'completions': {
          'child_1': ['2026-08-11', '2026-08-10']
        }
      };

      final model = ExerciseModel.fromMap(map, 'ex_123');

      expect(model.id, 'ex_123');
      expect(model.familyId, 'fam_123');
      expect(model.title, 'Plank Challenge ⏱️');
      expect(model.description, 'Hold plank position for 30 seconds.');
      expect(model.videoUrl, 'https://youtube.com/...');
      expect(model.points, 15);
      expect(model.createdAt.day, now.day);
      expect(model.completions['child_1'], ['2026-08-11', '2026-08-10']);
    });

    test('should map from Map with ISO String date correctly', () {
      final isoDate = '2026-08-11T12:00:00.000Z';
      final map = {
        'familyId': 'fam_123',
        'title': 'Stretch 🧘‍♂️',
        'description': 'Stretch your limbs.',
        'videoUrl': null,
        'points': 5,
        'createdAt': isoDate,
        'completions': {}
      };

      final model = ExerciseModel.fromMap(map, 'ex_456');

      expect(model.id, 'ex_456');
      expect(model.createdAt, DateTime.parse(isoDate));
      expect(model.completions, isEmpty);
    });

    test('should map toMap correctly', () {
      final now = DateTime.now();
      final entity = ExerciseEntity(
        id: 'ex_789',
        familyId: 'fam_abc',
        title: 'Squats 🏋️',
        description: 'Do 20 squats.',
        videoUrl: 'https://video.link',
        points: 20,
        createdAt: now,
        completions: {
          'child_abc': ['2026-08-11']
        },
      );

      final model = ExerciseModel.fromEntity(entity);
      final map = model.toMap();

      expect(map['familyId'], 'fam_abc');
      expect(map['title'], 'Squats 🏋️');
      expect(map['points'], 20);
      expect((map['createdAt'] as Timestamp).toDate().day, now.day);
      expect(map['completions']['child_abc'], ['2026-08-11']);
    });
  });
}
