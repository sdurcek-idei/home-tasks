import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/services/app_config.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/test_model.dart';
import '../../data/models/textbook_model.dart';
import '../../data/services/gemini_service.dart';

class TestProvider extends ChangeNotifier {
  List<TestModel> _tests = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<TestModel> get tests => _tests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Mock data for in-memory persistence
  static final List<TestModel> _mockTests = [
    TestModel(
      id: 'mock_t1',
      title: 'Opakovanie matematiky',
      subject: 'Matematika',
      childId: 'child_1',
      parentId: 'parent_1',
      status: 'pending',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      questions: [
        TestQuestionModel(
          id: 'mock_m1',
          type: 'multiple_choice',
          question: 'Koľko je 45 + 18?',
          options: ['53', '63', '61', '73'],
          correctAnswer: '63',
          explanation: 'Sčítame 45 + 10 = 55, a potom pripočítame 8: 55 + 8 = 63.',
        ),
        TestQuestionModel(
          id: 'mock_m2',
          type: 'fill_in_the_blank',
          question: 'Doplň chýbajúce znamienko (+ alebo -): 72 _ 12 = 60',
          correctAnswer: '-',
          explanation: 'Keďže výsledok 60 je menší ako 72, museli sme odčítať (-).',
        ),
      ],
    ),
  ];

  // In-memory learning profile for Mock Mode
  static final Map<String, Map<String, Map<String, dynamic>>> _mockLearningProfiles = {};

  /// Loads tests assigned to a specific child
  Future<void> loadTestsForChild(String familyId, String childId) async {
    _isLoading = true;
    _errorMessage = null;
    _tests = [];
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        _tests = _mockTests.where((t) => t.childId == childId).toList();
      } else {
        final snap = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .where('childId', isEqualTo: childId)
            .get();
        
        _tests = snap.docs.map((doc) => TestModel.fromMap(doc.data(), doc.id)).toList();
        _tests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads all tests for the family parent view
  Future<void> loadTestsForParent(String familyId) async {
    _isLoading = true;
    _errorMessage = null;
    _tests = [];
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        _tests = List.from(_mockTests);
      } else {
        final snap = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .get();
        
        _tests = snap.docs.map((doc) => TestModel.fromMap(doc.data(), doc.id)).toList();
        _tests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads child's learning profile error log
  Future<Map<String, Map<String, dynamic>>> loadLearningProfile(
    String familyId,
    String childId,
  ) async {
    if (AppConfig.useMockData) {
      return _mockLearningProfiles[childId] ?? {};
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('families')
          .doc(familyId)
          .collection('members')
          .doc(childId)
          .collection('learning_profile')
          .doc('errors')
          .get();

      if (!doc.exists) return {};
      final data = doc.data() ?? {};
      return Map<String, Map<String, dynamic>>.from(data);
    } catch (e) {
      return {};
    }
  }

  /// Generates and assigns a test based on textbook materials scope
  Future<void> generateAndAssignTest({
    required String familyId,
    required String childId,
    required String parentId,
    required String subject,
    required String title,
    required List<TextbookPageModel> pagesScope,
    required String quickScanConcepts, // Direct photo upload OCR concepts if any
    int count = 4,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Compile materials text
      String materials = quickScanConcepts;
      if (pagesScope.isNotEmpty) {
        materials += "\n" + pagesScope.map((p) => "Strana ${p.pageNumber} (${p.chapter}): ${p.concepts}").join("\n");
      }

      if (materials.trim().isEmpty) {
        throw Exception("Žiadna látka na testovanie nebola vybraná. Skontrolujte odfotené stránky.");
      }

      // 2. Load child's learning profile errors to include in AI prompt
      final profile = await loadLearningProfile(familyId, childId);
      String errorHistory = "";
      if (profile.isNotEmpty) {
        // Sort and pick top 3 concepts with most errors
        final sortedErrors = profile.entries.toList()
          ..sort((a, b) => ((b.value['errorCount'] ?? 0) as num).compareTo((a.value['errorCount'] ?? 0) as num));
        final topErrors = sortedErrors.take(3).map((e) => "${e.key} (chybené: ${e.value['errorCount']}x)").join(", ");
        errorHistory = "Dieťa nedávno robilo chyby v: $topErrors.";
      }

      // 3. Call Gemini to generate questions
      final questions = await GeminiService.generateTest(
        subject: subject,
        materialsText: materials,
        errorHistory: errorHistory,
        count: count,
      );


      // 4. Save test to database
      final id = const Uuid().v4();
      final newTest = TestModel(
        id: id,
        title: title.isEmpty ? "Test: $subject" : title,
        subject: subject,
        childId: childId,
        parentId: parentId,
        status: 'pending',
        createdAt: DateTime.now(),
        questions: questions,
      );

      if (AppConfig.useMockData) {
        _mockTests.insert(0, newTest);
        _tests = _mockTests.where((t) => t.childId == childId).toList();
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .doc(id)
            .set(newTest.toMap());
        _tests.insert(0, newTest);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Directly saves a prepared TestModel to storage/database
  Future<void> assignDirectTest({
    required String familyId,
    required TestModel test,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        _mockTests.insert(0, test);
        _tests = _mockTests.where((t) => t.childId == test.childId || t.parentId == test.parentId).toList();
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .doc(test.id)
            .set(test.toMap());
        _tests.insert(0, test);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Child submits handwriting photo proof for a transcription test
  Future<void> submitTranscriptionPhoto({
    required String familyId,
    required String testId,
    required String photoUrl,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        final idx = _mockTests.indexWhere((t) => t.id == testId);
        if (idx != -1) {
          final t = _mockTests[idx];
          _mockTests[idx] = TestModel(
            id: t.id,
            title: t.title,
            subject: t.subject,
            childId: t.childId,
            parentId: t.parentId,
            status: 'submitted',
            createdAt: t.createdAt,
            questions: t.questions,
            isTranscription: true,
            transcriptionText: t.transcriptionText,
            submittedPhotoUrl: photoUrl,
            rewardPoints: t.rewardPoints,
          );
        }
        _tests = List.from(_mockTests);
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .doc(testId)
            .update({
          'status': 'submitted',
          'submittedPhotoUrl': photoUrl,
        });

        final idx = _tests.indexWhere((t) => t.id == testId);
        if (idx != -1) {
          final t = _tests[idx];
          _tests[idx] = TestModel(
            id: t.id,
            title: t.title,
            subject: t.subject,
            childId: t.childId,
            parentId: t.parentId,
            status: 'submitted',
            createdAt: t.createdAt,
            questions: t.questions,
            isTranscription: true,
            transcriptionText: t.transcriptionText,
            submittedPhotoUrl: photoUrl,
            rewardPoints: t.rewardPoints,
          );
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Parent grades a transcription test (error count -> grade calculation -> points awarded)
  /// Penalty rule: Every 2 errors drops grade by 1 (0-1 error = 1, 2-3 errors = 2, 4-5 = 3, 6-7 = 4, 8+ = 5)
  Future<void> gradeTranscriptionTest({
    required String familyId,
    required String childId,
    required String testId,
    required int errorCount,
    required String gradedPhotoUrl,
    required String parentFeedback,
    required AuthProvider authProvider,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final testIdx = _tests.indexWhere((t) => t.id == testId);
      final test = testIdx != -1 ? _tests[testIdx] : null;
      final maxPoints = test?.rewardPoints ?? 50;

      // Calculate grade (1-5) and score multiplier based on 2 errors per grade step
      int computedGrade = 1;
      double scoreMultiplier = 1.0;

      if (errorCount >= 8) {
        computedGrade = 5;
        scoreMultiplier = 0.0;
      } else if (errorCount >= 6) {
        computedGrade = 4;
        scoreMultiplier = 0.4;
      } else if (errorCount >= 4) {
        computedGrade = 3;
        scoreMultiplier = 0.6;
      } else if (errorCount >= 2) {
        computedGrade = 2;
        scoreMultiplier = 0.8;
      } else {
        computedGrade = 1;
        scoreMultiplier = 1.0;
      }

      final scorePercentage = (scoreMultiplier * 100).round();
      final pointsEarned = (maxPoints * scoreMultiplier).round();

      final gradedTest = TestModel(
        id: testId,
        title: test?.title ?? "Prepísové cvičenie",
        subject: test?.subject ?? "Slovenský jazyk",
        childId: childId,
        parentId: test?.parentId ?? "",
        status: 'completed',
        score: scorePercentage,
        pointsEarned: pointsEarned,
        createdAt: test?.createdAt ?? DateTime.now(),
        completedAt: DateTime.now(),
        questions: test?.questions ?? [],
        isTranscription: true,
        transcriptionText: test?.transcriptionText,
        submittedPhotoUrl: test?.submittedPhotoUrl,
        gradedPhotoUrl: gradedPhotoUrl,
        errorCount: errorCount,
        grade: computedGrade,
        rewardPoints: maxPoints,
        parentFeedback: parentFeedback,
      );

      if (AppConfig.useMockData) {
        final mockIdx = _mockTests.indexWhere((t) => t.id == testId);
        if (mockIdx != -1) {
          _mockTests[mockIdx] = gradedTest;
        }
        _tests = List.from(_mockTests);
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .doc(testId)
            .set(gradedTest.toMap());

        if (testIdx != -1) {
          _tests[testIdx] = gradedTest;
        }
      }

      // Award points to child
      if (pointsEarned > 0) {
        await authProvider.adjustChildPoints(
          childId,
          pointsEarned,
          "Prepísové cvičenie - Známka $computedGrade ($errorCount chýb)",
        );
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Submits test answers, grades them, updates points, and writes to learning profile
  Future<void> submitTestAnswers({
    required String familyId,
    required String childId,
    required TestModel test,
    required List<TestQuestionModel> answeredQuestions,
    required AuthProvider authProvider,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      int correctCount = 0;
      final Map<String, dynamic> errorUpdates = {};

      for (var q in answeredQuestions) {
        bool isCorrect = false;

        if (q.type == 'matching') {
          // Compare pairs: all child connections must match correct pairs
          isCorrect = true;
          final correctPairs = q.pairs ?? {};
          final childPairs = q.childAnswerPairs ?? {};
          if (childPairs.length != correctPairs.length) {
            isCorrect = false;
          } else {
            for (var entry in correctPairs.entries) {
              if (childPairs[entry.key] != entry.value) {
                isCorrect = false;
                break;
              }
            }
          }
        } else {
          // Text comparison (trim and lowercase for case-insensitivity)
          final correct = (q.correctAnswer ?? '').trim().toLowerCase();
          final child = (q.childAnswer ?? '').trim().toLowerCase();
          isCorrect = (correct == child);
        }

        q.isCorrect = isCorrect;
        if (isCorrect) {
          correctCount++;
        } else {
          // Concept key for error profiling
          final conceptKey = q.question;
          errorUpdates[conceptKey] = {
            'errorCount': (AppConfig.useMockData 
                ? ((_mockLearningProfiles[childId]?[conceptKey]?['errorCount'] ?? 0) + 1)
                : FieldValue.increment(1)),
            'lastTested': Timestamp.now(),
          };
        }
      }

      // Calculate score percentage
      final scorePercentage = answeredQuestions.isEmpty
          ? 0
          : ((correctCount / answeredQuestions.length) * 100).round();
      
      // Reward logic: 10 points per correct answer
      final pointsEarned = correctCount * 10;

      // Create updated test object
      final completedTest = TestModel(
        id: test.id,
        title: test.title,
        subject: test.subject,
        childId: test.childId,
        parentId: test.parentId,
        status: 'completed',
        score: scorePercentage,
        pointsEarned: pointsEarned,
        createdAt: test.createdAt,
        completedAt: DateTime.now(),
        questions: answeredQuestions,
      );

      // 1. Save completed test
      if (AppConfig.useMockData) {
        final idx = _mockTests.indexWhere((t) => t.id == test.id);
        if (idx != -1) {
          _mockTests[idx] = completedTest;
        }
        
        // Save errors in mock profile
        if (!_mockLearningProfiles.containsKey(childId)) {
          _mockLearningProfiles[childId] = {};
        }
        errorUpdates.forEach((key, value) {
          _mockLearningProfiles[childId]![key] = value as Map<String, dynamic>;
        });

        _tests = _mockTests.where((t) => t.childId == childId).toList();
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('tests')
            .doc(test.id)
            .set(completedTest.toMap());

        // Update errors profile in Firestore
        if (errorUpdates.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('families')
              .doc(familyId)
              .collection('members')
              .doc(childId)
              .collection('learning_profile')
              .doc('errors')
              .set(errorUpdates, SetOptions(merge: true));
        }

        // Reload lists
        final idx = _tests.indexWhere((t) => t.id == test.id);
        if (idx != -1) {
          _tests[idx] = completedTest;
        }
      }

      // 2. Award points using AuthProvider
      if (pointsEarned > 0) {
        await authProvider.adjustChildPoints(
          childId,
          pointsEarned,
          "Vyriešenie testu: ${test.title} ($scorePercentage%)",
        );
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
