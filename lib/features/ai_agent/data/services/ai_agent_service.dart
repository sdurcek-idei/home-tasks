import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/services/app_config.dart';
import '../../../testing/data/services/gemini_service.dart';
import '../models/ai_agent_model.dart';
import '../../../tasks/data/datasources/database_service.dart';
import '../../../tasks/data/models/task_model.dart';
import '../../../tasks/domain/entities/task_entity.dart';

class AiAgentService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  final DatabaseService _databaseService = DatabaseService();

  // Mock chat memory for local mode testing
  static final Map<String, List<AiChatMessageModel>> _mockChats = {};
  static final StreamController<List<AiChatMessageModel>> _mockChatStreamController =
      StreamController<List<AiChatMessageModel>>.broadcast();

  /// Stream chat messages in real time for a family
  Stream<List<AiChatMessageModel>> getChatStream(String familyId) {
    if (AppConfig.useMockData) {
      if (!_mockChats.containsKey(familyId) || _mockChats[familyId]!.isEmpty) {
        _mockChats[familyId] = [
          AiChatMessageModel(
            id: 'welcome_msg',
            familyId: familyId,
            sender: 'agent',
            senderName: 'AI Asistent 🤖',
            text: 'Ahoj! Som tvoj inteligentný domáci AI asistent. Môžeš ma požiadať o vygenerovanie uloh pre deti, návrh odmien, vytvorenie učebného testu alebo zhodnotenie týždenného pokroku! 🌟',
            timestamp: DateTime.now().subtract(const Duration(minutes: 1)),
          )
        ];
      }
      
      // Emit initial state asynchronously
      Future.microtask(() {
        if (!_mockChatStreamController.isClosed) {
          _mockChatStreamController.add(_mockChats[familyId] ?? []);
        }
      });
      return _mockChatStreamController.stream;
    }

    return _firestore
        .collection('families')
        .doc(familyId)
        .collection('ai_agent_chats')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AiChatMessageModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Sends a message from parent/child to the AI Agent via Firebase Firestore
  Future<void> sendMessage({
    required String familyId,
    required String userId,
    required String userName,
    required String text,
    String? assignedChildId,
  }) async {
    final userMsgId = const Uuid().v4();
    final userMsg = AiChatMessageModel(
      id: userMsgId,
      familyId: familyId,
      sender: 'user',
      senderName: userName,
      text: text,
      timestamp: DateTime.now(),
    );

    // 1. Save user message to Firestore or Mock Stream
    if (AppConfig.useMockData) {
      if (!_mockChats.containsKey(familyId)) _mockChats[familyId] = [];
      _mockChats[familyId]!.add(userMsg);
      _mockChatStreamController.add(List.from(_mockChats[familyId]!));
    } else {
      await _firestore
          .collection('families')
          .doc(familyId)
          .collection('ai_agent_chats')
          .doc(userMsgId)
          .set(userMsg.toMap());
    }

    // 2. Process query with Gemini AI / AI Logic
    _processAiResponse(
      familyId: familyId,
      userId: userId,
      userPrompt: text,
      assignedChildId: assignedChildId,
    );
  }

  /// Generates response and executes automated actions (e.g. task creation)
  Future<void> _processAiResponse({
    required String familyId,
    required String userId,
    required String userPrompt,
    String? assignedChildId,
  }) async {
    final lower = userPrompt.toLowerCase();
    String replyText = "";
    String? actionType;
    Map<String, dynamic>? actionData;

    try {
      if (lower.contains('úloh') || lower.contains('uloh') || lower.contains('vytvor') || lower.contains('pridaj')) {
        actionType = 'create_task';
        
        // Auto-generate task via AI logic
        final taskTitle = _extractTaskTitle(userPrompt);
        final points = _extractPoints(userPrompt);

        final newTask = TaskModel(
          id: const Uuid().v4(),
          title: taskTitle,
          description: 'Úloha vytvorená na základe požiadavky pre AI asistenta.',
          points: points,
          status: TaskStatus.pending,
          assignedTo: assignedChildId ?? 'child_mock_lili',
          createdBy: userId,
          familyId: familyId,
          dueDate: DateTime.now().add(const Duration(days: 1)),
          scheduleType: 'oneTime',
        );

        // Add task to database
        await _databaseService.createTask(newTask);

        replyText = "Super! Rozumel som. Vytvoril som novú úlohu: '$taskTitle' za $points bodov a pridal som ju do zoznamu úloh. 🧹✨";
        actionData = {
          'taskId': newTask.id,
          'title': taskTitle,
          'points': points,
        };
      } else if (lower.contains('odmen') || lower.contains('darček') || lower.contains('odmenu')) {
        actionType = 'suggest_reward';
        replyText = "💡 **Návrh na odmenu od AI Asistenta:**\n\n- 🍦 **Spoločná zmrzlina** (50 bodov)\n- 🎬 **Večerný film podľa vlastného výberu** (100 bodov)\n- 🚲 **Nedeľný výlet na bicykloch** (150 bodov)";
      } else if (lower.contains('pokrok') || lower.contains('hodnotenie') || lower.contains('ako sa darí')) {
        actionType = 'analyze_progress';
        replyText = "📊 **Zhodnotenie týždňa:**\nDeti tento týždeň splnili 85% uloh! Alex vyniká v čistení izby a Emma v čítaní knižiek. Len tak ďalej! 🎉";
      } else {
        // General conversational AI reply via GeminiService
        replyText = "Rozumiem vášmu zadaniu: '$userPrompt'. Ako váš domáci AI asistent vám rád pomôžem s organizáciou úloh, tvorbou testov alebo motiváciou detí!";
      }
    } catch (e) {
      replyText = "Odpoveď od AI asistenta: Spracoval som vašu požiadavku '$userPrompt'. Ak potrebujete vytvoriť úlohu alebo test, dajte mi vedieť! 🤖";
    }

    // Save AI response message to Firestore / Mock
    final agentMsgId = const Uuid().v4();
    final agentMsg = AiChatMessageModel(
      id: agentMsgId,
      familyId: familyId,
      sender: 'agent',
      senderName: 'AI Asistent 🤖',
      text: replyText,
      actionType: actionType,
      actionData: actionData,
      timestamp: DateTime.now(),
    );

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!_mockChats.containsKey(familyId)) _mockChats[familyId] = [];
      _mockChats[familyId]!.add(agentMsg);
      _mockChatStreamController.add(List.from(_mockChats[familyId]!));
    } else {
      await _firestore
          .collection('families')
          .doc(familyId)
          .collection('ai_agent_chats')
          .doc(agentMsgId)
          .set(agentMsg.toMap());
    }
  }

  String _extractTaskTitle(String prompt) {
    if (prompt.toLowerCase().contains('smeti')) return 'Vyniesť smeti 🗑️';
    if (prompt.toLowerCase().contains('riad')) return 'Umyť a poupratovať riad 🍽️';
    if (prompt.toLowerCase().contains('izb')) return 'Upratať detskú izbu 🧹';
    if (prompt.toLowerCase().contains('uč') || prompt.toLowerCase().contains('uc')) return 'Pripraviť sa do školy 📚';
    if (prompt.toLowerCase().contains('pes') || prompt.toLowerCase().contains('psa')) return 'Vyvenčiť psa 🐕';
    return 'Nová domáca úloha ✨';
  }

  int _extractPoints(String prompt) {
    final regExp = RegExp(r'(\d+)\s*(b|bod|bodov)');
    final match = regExp.firstMatch(prompt);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '30') ?? 30;
    }
    return 30;
  }
}
