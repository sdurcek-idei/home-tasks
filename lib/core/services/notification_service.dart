import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_config.dart';

class NotificationService {
  FirebaseMessaging get _fcm => FirebaseMessaging.instance;
  final StreamController<String> _notificationStreamController = StreamController<String>.broadcast();

  Stream<String> get notificationStream => _notificationStreamController.stream;

  Future<void> initialize() async {
    if (AppConfig.useMockData || kIsWeb) {
      if (kDebugMode) {
        debugPrint("NotificationService: Skipped FCM init (Mock/Web mode).");
      }
      return;
    }

    try {
      // 1. Request Permission (iOS / Android 13+)
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (kDebugMode) {
        print('User granted permission: ${settings.authorizationStatus}');
      }

      // 2. Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('Got a message whilst in the foreground!');
          print('Message data: ${message.data}');
        }

        if (message.notification != null) {
          if (kDebugMode) {
            print('Message also contained a notification: ${message.notification?.title}');
          }
          _notificationStreamController.add("${message.notification?.title}: ${message.notification?.body}");
        }
      });

      // 3. Handle background messages
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (e) {
      if (kDebugMode) {
        print("NotificationService initialization failed: $e");
      }
    }
  }

  Future<String?> getToken() async {
    if (AppConfig.useMockData) {
      return "mock_fcm_token_${DateTime.now().millisecondsSinceEpoch}";
    }
    try {
      return await _fcm.getToken();
    } catch (e) {
      if (kDebugMode) {
        print("Error getting FCM token: $e");
      }
      return null;
    }
  }

  Future<void> subscribeToUserTopic(String userId) async {
    if (AppConfig.useMockData || kIsWeb) return;
    try {
      await _fcm.subscribeToTopic('user_$userId');
    } catch (e) {
      if (kDebugMode) {
        print("Error subscribing to topic user_$userId: $e");
      }
    }
  }

  Future<void> unsubscribeFromUserTopic(String userId) async {
    if (AppConfig.useMockData || kIsWeb) return;
    try {
      await _fcm.unsubscribeFromTopic('user_$userId');
    } catch (e) {
      if (kDebugMode) {
        print("Error unsubscribing from topic user_$userId: $e");
      }
    }
  }

  StreamSubscription<QuerySnapshot>? _firestoreNotificationsSubscription;

  void startListeningToFirestoreNotifications(String userId) {
    if (AppConfig.useMockData) return;
    _firestoreNotificationsSubscription?.cancel();
    
    _firestoreNotificationsSubscription = FirebaseFirestore.instance
        .collection('notifications')
        .where('recipientId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((snapshot) async {
          final prefs = await SharedPreferences.getInstance();
          final displayedIds = prefs.getStringList('displayed_notification_ids') ?? <String>[];
          final newDisplayedIds = List<String>.from(displayedIds);
          bool updatedPrefs = false;

          for (var change in snapshot.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final docId = change.doc.id;
              
              // Always try to mark it read in Firestore so it stops querying
              try {
                await change.doc.reference.update({'read': true});
              } catch (e) {
                debugPrint("Failed to update read status in Firestore: $e");
              }

              // If already displayed, skip showing the popup
              if (displayedIds.contains(docId)) {
                continue;
              }

              final data = change.doc.data();
              if (data != null) {
                final title = data['title'] as String? ?? 'Upozornenie';
                final body = data['body'] as String? ?? '';
                _notificationStreamController.add("$title: $body");
                
                newDisplayedIds.add(docId);
                updatedPrefs = true;
              }
            }
          }

          if (updatedPrefs) {
            // Cap list size at 100 to prevent unbounded growth
            if (newDisplayedIds.length > 100) {
              newDisplayedIds.removeRange(0, newDisplayedIds.length - 100);
            }
            await prefs.setStringList('displayed_notification_ids', newDisplayedIds);
          }
        });
  }

  void stopListeningToFirestoreNotifications() {
    _firestoreNotificationsSubscription?.cancel();
    _firestoreNotificationsSubscription = null;
  }

  /// Sends a notification. In a production app, this should call a backend Cloud Function
  /// to avoid exposing Firebase Service Account credentials in the client app.
  Future<void> triggerNotification({
    required String title,
    required String body,
    required String recipientId,
  }) async {
    if (AppConfig.useMockData) {
      if (kDebugMode) {
        print("[MOCK NOTIFICATION] To User: $recipientId | Title: $title | Body: $body");
      }
      _notificationStreamController.add("$title: $body");
      return;
    }
    
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': recipientId,
        'title': title,
        'body': body,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
      if (kDebugMode) {
        print("Notification added to Firestore for $recipientId: $title");
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error saving notification to Firestore: $e");
      }
    }
  }

  void dispose() {
    _firestoreNotificationsSubscription?.cancel();
    _notificationStreamController.close();
  }
}

// Global top-level background message handler for Firebase
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kDebugMode) {
    debugPrint("Handling a background message: ${message.messageId}");
  }
}
