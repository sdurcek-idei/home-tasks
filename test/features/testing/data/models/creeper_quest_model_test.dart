import 'package:flutter_test/flutter_test.dart';
import 'package:split_tasks_kids/features/testing/data/models/creeper_quest_model.dart';

void main() {
  group('CreeperQuestModel Tests', () {
    test('buildDefaultUnit3Quest returns 10 words with SVG illustrations', () {
      final quest = CreeperQuestModel.buildDefaultUnit3Quest(familyId: 'fam_1');
      expect(quest.words.length, 10);
      expect(quest.rewardPoints, 50);
      expect(quest.penaltyPoints, 20);
      expect(quest.maxMistakes, 10);
      expect(quest.words.first.word, 'ARMS');
      expect(quest.words.every((w) => w.svg != null && w.svg!.contains('<svg')), isTrue);
    });

    test('toMap and fromMap preserve all Creeper quest fields', () {
      final quest = CreeperQuestModel(
        id: 'q1',
        title: 'Unit 4: Animals',
        childId: 'child_1',
        parentId: 'parent_1',
        familyId: 'fam_1',
        deadline: 'Dnes do 20:00',
        rewardPoints: 60,
        penaltyPoints: 15,
        maxMistakes: 10,
        status: 'pending',
        createdAt: DateTime(2026, 12, 28),
        words: const [
          CreeperWordModel(word: 'dog', translation: 'Pes', hint: 'Šteká'),
        ],
      );

      final mapped = quest.toMap();
      final restored = CreeperQuestModel.fromMap(mapped, 'q1');

      expect(restored.id, 'q1');
      expect(restored.title, 'Unit 4: Animals');
      expect(restored.rewardPoints, 60);
      expect(restored.penaltyPoints, 15);
      expect(restored.words.length, 1);
      expect(restored.words.first.word, 'DOG');
      expect(restored.words.first.translation, 'Pes');
    });
  });
}
