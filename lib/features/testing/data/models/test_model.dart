import 'package:cloud_firestore/cloud_firestore.dart';

class TestQuestionModel {
  final String id;
  final String type; // 'multiple_choice', 'fill_in_the_blank', 'matching', 'open_ended'
  final String question;
  final List<String>? options; // for multiple_choice
  final Map<String, String>? pairs; // for matching
  final String? correctAnswer; // for others
  final String? explanation;
  
  // Child answers & results
  String? childAnswer;
  Map<String, String>? childAnswerPairs;
  bool? isCorrect;

  TestQuestionModel({
    required this.id,
    required this.type,
    required this.question,
    this.options,
    this.pairs,
    this.correctAnswer,
    this.explanation,
    this.childAnswer,
    this.childAnswerPairs,
    this.isCorrect,
  });

  factory TestQuestionModel.fromMap(Map<String, dynamic> map) {
    return TestQuestionModel(
      id: (map['id'] ?? '') as String,
      type: (map['type'] ?? '') as String,
      question: (map['question'] ?? '') as String,
      options: map['options'] != null ? List<String>.from(map['options'] as Iterable) : null,
      pairs: map['pairs'] != null ? Map<String, String>.from(map['pairs'] as Map) : null,
      correctAnswer: map['correctAnswer'] as String?,
      explanation: map['explanation'] as String?,
      childAnswer: map['childAnswer'] as String?,
      childAnswerPairs: map['childAnswerPairs'] != null ? Map<String, String>.from(map['childAnswerPairs'] as Map) : null,
      isCorrect: map['isCorrect'] as bool?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'question': question,
      if (options != null) 'options': options,
      if (pairs != null) 'pairs': pairs,
      if (correctAnswer != null) 'correctAnswer': correctAnswer,
      if (explanation != null) 'explanation': explanation,
      if (childAnswer != null) 'childAnswer': childAnswer,
      if (childAnswerPairs != null) 'childAnswerPairs': childAnswerPairs,
      if (isCorrect != null) 'isCorrect': isCorrect,
    };
  }
}

class TestModel {
  final String id;
  final String title;
  final String subject;
  final String childId;
  final String parentId;
  final String status; // 'pending', 'submitted', 'graded', 'completed'
  final int? score; // percentage, e.g. 80
  final int? pointsEarned;
  final DateTime createdAt;
  final DateTime? completedAt;
  final List<TestQuestionModel> questions;

  // New fields for transcription / photo grading tests & customizable rewards
  final bool isTranscription;
  final String? transcriptionText;
  final String? submittedPhotoUrl;
  final String? gradedPhotoUrl;
  final int? errorCount;
  final int? grade; // 1 to 5 (school grade)
  final int rewardPoints;
  final String? parentFeedback;

  const TestModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.childId,
    required this.parentId,
    required this.status,
    this.score,
    this.pointsEarned,
    required this.createdAt,
    this.completedAt,
    required this.questions,
    this.isTranscription = false,
    this.transcriptionText,
    this.submittedPhotoUrl,
    this.gradedPhotoUrl,
    this.errorCount,
    this.grade,
    this.rewardPoints = 50,
    this.parentFeedback,
  });

  static DateTime _parseDateTime(Object? val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.parse(val);
    if (val is DateTime) return val;
    return DateTime.now();
  }

  factory TestModel.fromMap(Map<String, Object?> map, String documentId) {
    final questionsList = (map['questions'] as List? ?? [])
        .map((e) => TestQuestionModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    return TestModel(
      id: documentId,
      title: (map['title'] ?? '') as String,
      subject: (map['subject'] ?? '') as String,
      childId: (map['childId'] ?? '') as String,
      parentId: (map['parentId'] ?? '') as String,
      status: (map['status'] ?? 'pending') as String,
      score: map['score'] as int?,
      pointsEarned: map['pointsEarned'] as int?,
      createdAt: _parseDateTime(map['createdAt']),
      completedAt: map['completedAt'] != null ? _parseDateTime(map['completedAt']) : null,
      questions: questionsList,
      isTranscription: (map['isTranscription'] ?? false) as bool,
      transcriptionText: map['transcriptionText'] as String?,
      submittedPhotoUrl: map['submittedPhotoUrl'] as String?,
      gradedPhotoUrl: map['gradedPhotoUrl'] as String?,
      errorCount: map['errorCount'] as int?,
      grade: map['grade'] as int?,
      rewardPoints: (map['rewardPoints'] ?? 50) as int,
      parentFeedback: map['parentFeedback'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'title': title,
      'subject': subject,
      'childId': childId,
      'parentId': parentId,
      'status': status,
      if (score != null) 'score': score,
      if (pointsEarned != null) 'pointsEarned': pointsEarned,
      'createdAt': Timestamp.fromDate(createdAt),
      if (completedAt != null) 'completedAt': Timestamp.fromDate(completedAt!),
      'questions': questions.map((e) => e.toMap()).toList(),
      'isTranscription': isTranscription,
      if (transcriptionText != null) 'transcriptionText': transcriptionText,
      if (submittedPhotoUrl != null) 'submittedPhotoUrl': submittedPhotoUrl,
      if (gradedPhotoUrl != null) 'gradedPhotoUrl': gradedPhotoUrl,
      if (errorCount != null) 'errorCount': errorCount,
      if (grade != null) 'grade': grade,
      'rewardPoints': rewardPoints,
      if (parentFeedback != null) 'parentFeedback': parentFeedback,
    };
  }

  Map<String, Object?> toMockMap() {
    return {
      'title': title,
      'subject': subject,
      'childId': childId,
      'parentId': parentId,
      'status': status,
      if (score != null) 'score': score,
      if (pointsEarned != null) 'pointsEarned': pointsEarned,
      'createdAt': createdAt.toIso8601String(),
      if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
      'questions': questions.map((e) => e.toMap()).toList(),
      'isTranscription': isTranscription,
      if (transcriptionText != null) 'transcriptionText': transcriptionText,
      if (submittedPhotoUrl != null) 'submittedPhotoUrl': submittedPhotoUrl,
      if (gradedPhotoUrl != null) 'gradedPhotoUrl': gradedPhotoUrl,
      if (errorCount != null) 'errorCount': errorCount,
      if (grade != null) 'grade': grade,
      'rewardPoints': rewardPoints,
      if (parentFeedback != null) 'parentFeedback': parentFeedback,
    };
  }
}

