import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_tasks_kids/core/services/app_config.dart';
import 'package:split_tasks_kids/features/auth/data/datasources/auth_service.dart';
import 'package:split_tasks_kids/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:split_tasks_kids/features/auth/presentation/providers/auth_provider.dart';
import 'package:split_tasks_kids/features/testing/data/models/test_model.dart';
import 'package:split_tasks_kids/features/testing/presentation/providers/test_provider.dart';

void main() {
  setUpAll(() {
    AppConfig.useMockData = true;
  });

  group('TestQuestionModel Parsing Tests', () {
    test('should parse multiple choice questions correctly', () {
      final map = {
        'id': 'q1',
        'type': 'multiple_choice',
        'question': 'What is 5 + 5?',
        'options': ['8', '9', '10', '11'],
        'correctAnswer': '10',
        'explanation': '5 + 5 is 10.',
      };

      final q = TestQuestionModel.fromMap(map);

      expect(q.id, 'q1');
      expect(q.type, 'multiple_choice');
      expect(q.question, 'What is 5 + 5?');
      expect(q.options, containsAll(['8', '9', '10', '11']));
      expect(q.correctAnswer, '10');
      expect(q.explanation, '5 + 5 is 10.');
    });

    test('should parse matching questions correctly', () {
      final map = {
        'id': 'q3',
        'type': 'matching',
        'question': 'Match animals with sounds:',
        'pairs': {'dog': 'bark', 'cat': 'meow'},
        'explanation': 'Dogs bark and cats meow.',
      };

      final q = TestQuestionModel.fromMap(map);

      expect(q.id, 'q3');
      expect(q.type, 'matching');
      expect(q.pairs, equals({'dog': 'bark', 'cat': 'meow'}));
      expect(q.explanation, 'Dogs bark and cats meow.');
    });
  });

  group('TestModel JSON Serialization/Deserialization', () {
    test('should map from Map with ISO String date and serialize back correctly', () {
      final now = DateTime.now();
      final map = {
        'title': 'Math Exam',
        'subject': 'Matematika',
        'childId': 'child_123',
        'parentId': 'parent_123',
        'status': 'pending',
        'createdAt': now.toIso8601String(),
        'questions': [
          {
            'id': 'q1',
            'type': 'open_ended',
            'question': 'Capital of Slovakia?',
            'correctAnswer': 'Bratislava',
            'explanation': 'Bratislava is the capital.',
          }
        ]
      };

      final model = TestModel.fromMap(map, 'test_id_999');

      expect(model.id, 'test_id_999');
      expect(model.title, 'Math Exam');
      expect(model.subject, 'Matematika');
      expect(model.childId, 'child_123');
      expect(model.status, 'pending');
      expect(model.questions.length, 1);
      expect(model.questions.first.question, 'Capital of Slovakia?');

      final serialized = model.toMockMap();
      expect(serialized['title'], 'Math Exam');
      expect(serialized['createdAt'], now.toIso8601String());
    });
  });

  group('TestProvider Grading and Reward Point Calculations', () {
    test('should grade multiple choice and matching questions and adjust child points', () async {
      // Arrange
      final authService = AuthService();
      final authRepository = AuthRepositoryImpl(authService);
      final authProvider = AuthProvider(authRepository);

      // Perform mock login to set up active user and child
      await authProvider.login('parent@example.com', 'password123');
      expect(authProvider.children.isNotEmpty, isTrue);
      final child = authProvider.children.first;
      final initialPoints = child.points;

      final testProvider = TestProvider();
      
      // Act 1: Generate and assign a test
      await testProvider.generateAndAssignTest(
        familyId: 'mock_family',
        childId: child.uid,
        parentId: authProvider.currentUser!.uid,
        subject: 'Matematika',
        title: 'Review test',
        pagesScope: [],
        quickScanConcepts: 'Math concepts',
      );

      expect(testProvider.tests.isNotEmpty, isTrue);
      final assignedTest = testProvider.tests.first;

      // Create answered questions based on mock generated questions
      final answeredQuestions = assignedTest.questions.map((q) => TestQuestionModel(
        id: q.id,
        type: q.type,
        question: q.question,
        options: q.options != null ? List<String>.from(q.options!) : null,
        pairs: q.pairs != null ? Map<String, String>.from(q.pairs!) : null,
        correctAnswer: q.correctAnswer,
        explanation: q.explanation,
      )).toList();

      // Answer 3 questions correctly and 1 incorrectly
      // MC: correct is '63'
      answeredQuestions[0].childAnswer = '63';
      // FIB: correct is '-'
      answeredQuestions[1].childAnswer = '-';
      // Matching: correct pairs: {'10 * 3': '30', '15 : 3': '5', '6 * 2': '12'}
      answeredQuestions[2].childAnswerPairs = {'10 * 3': '30', '15 : 3': '5', '6 * 2': '12'};
      // Open Ended: correct is '8', child answers '9' (incorrect)
      answeredQuestions[3].childAnswer = '9';

      // Act 2: Submit test answers
      await testProvider.submitTestAnswers(
        familyId: 'mock_family',
        childId: child.uid,
        test: assignedTest,
        answeredQuestions: answeredQuestions,
        authProvider: authProvider,
      );

      // Assert
      // 3 out of 4 correct => 75% score
      // Points earned: 3 correct * 10 = 30 points
      final completedTest = testProvider.tests.firstWhere((t) => t.id == assignedTest.id);
      expect(completedTest.status, 'completed');
      expect(completedTest.score, 75);
      expect(completedTest.pointsEarned, 30);

      // Check points updated on child
      expect(authProvider.children.first.points, initialPoints + 30);
    });
  });
}
