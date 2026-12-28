import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/models/ai_agent_model.dart';
import '../../data/services/ai_agent_service.dart';

class AiAgentProvider extends ChangeNotifier {
  final AiAgentService _aiAgentService = AiAgentService();

  List<AiChatMessageModel> _messages = [];
  bool _isLoading = false;
  StreamSubscription<List<AiChatMessageModel>>? _chatSubscription;
  String? _activeFamilyId;

  List<AiChatMessageModel> get messages => _messages;
  bool get isLoading => _isLoading;

  void initChatStream(String familyId) {
    if (_activeFamilyId == familyId && _chatSubscription != null) return;
    
    _activeFamilyId = familyId;
    _chatSubscription?.cancel();
    
    _chatSubscription = _aiAgentService.getChatStream(familyId).listen(
      (newMessages) {
        _messages = newMessages;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint("AI Agent chat stream error: $e");
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> sendMessage({
    required String familyId,
    required String userId,
    required String userName,
    required String text,
    String? assignedChildId,
  }) async {
    if (text.trim().isEmpty) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _aiAgentService.sendMessage(
        familyId: familyId,
        userId: userId,
        userName: userName,
        text: text,
        assignedChildId: assignedChildId,
      );
    } catch (e) {
      debugPrint("Failed to send AI Agent message: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _chatSubscription?.cancel();
    super.dispose();
  }
}
