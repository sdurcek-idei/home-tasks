import 'package:cloud_firestore/cloud_firestore.dart';

class AiChatMessageModel {
  final String id;
  final String familyId;
  final String sender; // 'user' or 'agent'
  final String senderName;
  final String text;
  final String? actionType; // e.g. 'create_task', 'suggest_reward', 'generate_test'
  final Map<String, dynamic>? actionData;
  final DateTime timestamp;

  AiChatMessageModel({
    required this.id,
    required this.familyId,
    required this.sender,
    required this.senderName,
    required this.text,
    this.actionType,
    this.actionData,
    required this.timestamp,
  });

  factory AiChatMessageModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedTime;
    final rawTime = map['timestamp'];
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else {
      parsedTime = DateTime.now();
    }

    return AiChatMessageModel(
      id: id,
      familyId: map['familyId'] ?? '',
      sender: map['sender'] ?? 'agent',
      senderName: map['senderName'] ?? 'AI Asistent',
      text: map['text'] ?? '',
      actionType: map['actionType'],
      actionData: map['actionData'] != null ? Map<String, dynamic>.from(map['actionData']) : null,
      timestamp: parsedTime,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'familyId': familyId,
      'sender': sender,
      'senderName': senderName,
      'text': text,
      'actionType': actionType,
      'actionData': actionData,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  Map<String, dynamic> toMockMap() {
    return {
      'id': id,
      'familyId': familyId,
      'sender': sender,
      'senderName': senderName,
      'text': text,
      'actionType': actionType,
      'actionData': actionData,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
