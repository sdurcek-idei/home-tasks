import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/colors.dart';
import '../../features/tasks/domain/entities/task_entity.dart';
import '../../features/auth/domain/entities/user_entity.dart';

String _getFormattedDueDate(TaskEntity task) {
  if (task.taskType == 'duty') {
    return 'Každý deň';
  }
  final now = DateTime.now();
  
  String timeStr = '';
  if (task.timeOfDay != null && task.timeOfDay!.isNotEmpty) {
    if (task.timeOfDay == 'morning') timeStr = 'Ráno';
    else if (task.timeOfDay == 'afternoon') timeStr = 'Poobede';
    else if (task.timeOfDay == 'evening') timeStr = 'Večer';
    else timeStr = task.timeOfDay!;
  }
  
  if (task.dueDate != null) {
    final due = task.dueDate!;
    if (due.year == now.year && due.month == now.month && due.day == now.day) {
      return 'Dnes${timeStr.isNotEmpty ? ' ($timeStr)' : ''}';
    }
    final tomorrow = now.add(const Duration(days: 1));
    if (due.year == tomorrow.year && due.month == tomorrow.month && due.day == tomorrow.day) {
      return 'Zajtra${timeStr.isNotEmpty ? ' ($timeStr)' : ''}';
    }
    return '${due.day}. ${due.month}.${timeStr.isNotEmpty ? ' ($timeStr)' : ''}';
  }
  
  return timeStr.isNotEmpty ? timeStr : 'Dnes';
}

String _getFormattedDueDateMap(Map<String, dynamic> tData) {
  final taskType = tData['taskType'] as String? ?? 'chore';
  if (taskType == 'duty') {
    return 'Každý deň';
  }
  final now = DateTime.now();
  final timeOfDay = tData['timeOfDay'] as String?;
  
  String timeStr = '';
  if (timeOfDay != null && timeOfDay.isNotEmpty) {
    if (timeOfDay == 'morning') timeStr = 'Ráno';
    else if (timeOfDay == 'afternoon') timeStr = 'Poobede';
    else if (timeOfDay == 'evening') timeStr = 'Večer';
    else timeStr = timeOfDay;
  }
  
  final dueDateVal = tData['dueDate'];
  if (dueDateVal != null) {
    DateTime? due;
    if (dueDateVal is Timestamp) {
      due = dueDateVal.toDate();
    } else if (dueDateVal is String) {
      due = DateTime.tryParse(dueDateVal);
    }
    
    if (due != null) {
      if (due.year == now.year && due.month == now.month && due.day == now.day) {
        return 'Dnes${timeStr.isNotEmpty ? ' ($timeStr)' : ''}';
      }
      final tomorrow = now.add(const Duration(days: 1));
      if (due.year == tomorrow.year && due.month == tomorrow.month && due.day == tomorrow.day) {
        return 'Zajtra${timeStr.isNotEmpty ? ' ($timeStr)' : ''}';
      }
      return '${due.day}. ${due.month}.${timeStr.isNotEmpty ? ' ($timeStr)' : ''}';
    }
  }
  
  return timeStr.isNotEmpty ? timeStr : 'Dnes';
}

@pragma('vm:entry-point')
Future<void> backgroundCallback(Uri? uri) async {
  if (kIsWeb) return;
  if (uri?.host == 'completeTask' || uri?.host == 'approveTask') {
    final taskId = uri?.queryParameters['id'];
    if (taskId != null) {
      await Firebase.initializeApp();
      final firestore = FirebaseFirestore.instance;
      
      final docRef = firestore.collection('tasks').doc(taskId);
      final doc = await docRef.get();
      if (doc.exists) {
        final data = doc.data()!;
        final scheduleType = data['scheduleType'] as String? ?? 'oneTime';
        final taskType = data['taskType'] as String? ?? 'chore';
        final assignedTo = data['assignedTo'] as String?;
        final points = (data['points'] as num? ?? 0).toInt();
        
        final todayStr = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
        
        if (uri?.host == 'approveTask') {
          // Parent approved the task/duty directly from the widget
          final batch = firestore.batch();
          
          if (scheduleType != 'oneTime') {
            final lastComp = (data['lastCompletedDate'] as String?) ?? todayStr;
            batch.update(docRef, {
              'lastApprovedDate': lastComp,
              'approvedAt': FieldValue.serverTimestamp(),
            });
          } else {
            batch.update(docRef, {
              'status': 'approved',
              'approvedAt': FieldValue.serverTimestamp(),
            });
          }
          
          if (assignedTo != null) {
            final userRef = firestore.collection('users').doc(assignedTo);
            batch.update(userRef, {
              'points': FieldValue.increment(points),
            });
          }
          
          await batch.commit();
        } else {
          // Toggle child task completion status
          bool isCurrentCompleted = false;
          if (scheduleType != 'oneTime') {
            final lastCompletedDate = data['lastCompletedDate'] as String?;
            isCurrentCompleted = lastCompletedDate == todayStr;
          } else {
            final status = data['status'] as String? ?? 'pending';
            isCurrentCompleted = status == 'completed' || status == 'approved';
          }
          
          final updates = <String, dynamic>{};

          if (isCurrentCompleted) {
            // Toggle back to pending
            if (scheduleType != 'oneTime') {
              updates['lastCompletedDate'] = null;
              updates['lastApprovedDate'] = null;
              updates['completedAt'] = null;
            } else {
              updates['status'] = 'pending';
              updates['completedAt'] = null;
            }
            
            if (taskType == 'duty' && assignedTo != null) {
              final userRef = firestore.collection('users').doc(assignedTo);
              await firestore.runTransaction((transaction) async {
                final userDoc = await transaction.get(userRef);
                if (userDoc.exists) {
                  final currentPoints = (userDoc.data()?['points'] as num? ?? 0).toInt();
                  transaction.update(userRef, {'points': currentPoints - points});
                }
              });
            }
          } else {
            // Toggle to completed
            if (taskType == 'chore') {
              if (scheduleType != 'oneTime') {
                updates['lastCompletedDate'] = todayStr;
                updates['lastApprovedDate'] = null;
                updates['completedAt'] = FieldValue.serverTimestamp();
              } else {
                updates['status'] = 'completed';
                updates['completedAt'] = FieldValue.serverTimestamp();
              }
            } else if (taskType == 'duty') {
              if (scheduleType != 'oneTime') {
                updates['lastCompletedDate'] = todayStr;
                updates['lastApprovedDate'] = todayStr;
                updates['completedAt'] = FieldValue.serverTimestamp();
              } else {
                updates['status'] = 'approved';
                updates['completedAt'] = FieldValue.serverTimestamp();
              }
              
              if (assignedTo != null) {
                final userRef = firestore.collection('users').doc(assignedTo);
                await firestore.runTransaction((transaction) async {
                  final userDoc = await transaction.get(userRef);
                  if (userDoc.exists) {
                    final currentPoints = (userDoc.data()?['points'] as num? ?? 0).toInt();
                    transaction.update(userRef, {'points': currentPoints + points});
                  }
                });
              }
            }
          }
          await docRef.update(updates);
        }
        
        // Background sync to update the widget preference data
        final familyId = await HomeWidget.getWidgetData<String>('family_id');
        if (familyId != null) {
          final tasksQuery = await firestore
              .collection('tasks')
              .where('familyId', isEqualTo: familyId)
              .get();
              
          final usersQuery = await firestore
              .collection('users')
              .where('familyId', isEqualTo: familyId)
              .get();

          final List<Map<String, dynamic>> widgetTasksList = [];
          
          for (var doc in tasksQuery.docs) {
            final tData = doc.data();
            final tId = doc.id;
            final tType = tData['taskType'] as String? ?? 'chore';
            final tTitle = tData['title'] as String? ?? '';
            final tPoints = (tData['points'] as num? ?? 0).toInt();
            final tAssignedTo = tData['assignedTo'] as String? ?? '';
            final tScheduleType = tData['scheduleType'] as String? ?? 'oneTime';
            
            bool isActive = false;
            final now = DateTime.now();
            final weekday = now.weekday;
            if (tScheduleType == 'everyday') {
              isActive = true;
            } else if (tScheduleType == 'schoolDay') {
              isActive = weekday >= 1 && weekday <= 5;
            } else if (tScheduleType == 'vacation') {
              isActive = weekday == 6 || weekday == 7;
            } else if (tScheduleType == 'specificDays') {
              final scheduleDays = List<int>.from(tData['scheduleDays'] as List<dynamic>? ?? []);
              isActive = scheduleDays.contains(weekday);
            } else if (tScheduleType == 'oneTime') {
              final dateStr = tData['date'] as String? ?? '';
              isActive = dateStr == todayStr;
            }

            if (isActive) {
              final childDoc = usersQuery.docs.firstWhere(
                (u) => u.id == tAssignedTo,
                orElse: () => usersQuery.docs.first,
              );
              final childName = childDoc.data()['displayName'] as String? ?? 'N/A';
              
              String status = 'pending';
              if (tScheduleType != 'oneTime') {
                final lastComp = tData['lastCompletedDate'] as String?;
                final lastAppr = tData['lastApprovedDate'] as String?;
                if (lastComp == todayStr) {
                  status = lastAppr == todayStr ? 'approved' : 'completed';
                }
              } else {
                status = tData['status'] as String? ?? 'pending';
              }

              // Update the tapped task status
              var finalStatus = status;
              if (tId == taskId) {
                if (uri?.host == 'approveTask') {
                  finalStatus = 'approved';
                } else {
                  finalStatus = (status == 'completed' || status == 'approved') ? 'pending' : (tType == 'duty' ? 'approved' : 'completed');
                }
              }

              // Filter out tasks approved on a previous day (shown max 1 day = today)
              if (finalStatus == 'approved') {
                bool isApprovedToday = false;
                final lastAppr = tData['lastApprovedDate'] as String?;
                if (lastAppr == todayStr) {
                  isApprovedToday = true;
                } else {
                  final approvedAtVal = tData['approvedAt'];
                  DateTime? approvedAt;
                  if (approvedAtVal is Timestamp) approvedAt = approvedAtVal.toDate();
                  else if (approvedAtVal is String) approvedAt = DateTime.tryParse(approvedAtVal);

                  if (approvedAt != null) {
                    final appDateStr = "${approvedAt.year}-${approvedAt.month.toString().padLeft(2, '0')}-${approvedAt.day.toString().padLeft(2, '0')}";
                    if (appDateStr == todayStr) isApprovedToday = true;
                  } else {
                    final dateStr = tData['date'] as String? ?? '';
                    if (dateStr == todayStr) isApprovedToday = true;
                    if (tId == taskId && uri?.host == 'approveTask') isApprovedToday = true;
                  }
                }
                if (!isApprovedToday) continue;
              }

              final priorityVal = tData['priority'] as String? ?? 'medium';
              String priorityText = '';
              if (tType == 'chore') {
                if (priorityVal == 'high') priorityText = 'Vysoká';
                else if (priorityVal == 'medium') priorityText = 'Stredná';
                else priorityText = 'Nízka';
              }

              final tIconKey = tData['iconKey'] as String? ?? '';
              widgetTasksList.add({
                'id': tId,
                'title': tTitle,
                'points': tPoints,
                'childName': childName,
                'status': finalStatus,
                'type': tType,
                'dueDate': _getFormattedDueDateMap(tData),
                'priority': priorityVal,
                'priorityText': priorityText,
                'iconKey': tIconKey,
              });
            }
          }
          
          await HomeWidget.saveWidgetData<String>('widget_tasks_json', jsonEncode(widgetTasksList));
          await HomeWidget.updateWidget(
            name: 'TodoWidgetProvider',
            androidName: 'TodoWidgetProvider',
          );
          await HomeWidget.updateWidget(
            name: 'ParentWidgetProvider',
            androidName: 'ParentWidgetProvider',
          );
        }
      }
    }
  }
}

class WidgetService {
  static const String _tasksJsonKey = 'widget_tasks_json';

  static Future<void> initialize() async {
    if (kIsWeb) return;
    try {
      await HomeWidget.registerBackgroundCallback(backgroundCallback);
    } catch (_) {}
  }

  static Future<void> updateWidgetTasks(
    List<TaskEntity> tasks,
    List<UserEntity> children,
    String dayMode,
    String familyId,
  ) async {
    if (kIsWeb) return;
    try {
      final todayStr = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
      
      // Save metadata for background tasks
      await HomeWidget.saveWidgetData<String>('family_id', familyId);
      await HomeWidget.saveWidgetData<String>('day_mode', dayMode);

      // Save children names list and theme indices
      final childrenNames = children.map((c) => c.displayName).toList();
      await HomeWidget.saveWidgetData<String>('widget_children_names', jsonEncode(childrenNames));
      final Map<String, int> childThemesMap = {};
      for (final c in children) {
        childThemesMap[c.displayName] = c.themeIndex ?? AppColors.getDefaultThemeIndexForName(c.displayName, c.avatarUrl);
      }
      await HomeWidget.saveWidgetData<String>('widget_children_themes', jsonEncode(childThemesMap));
      
      try {
        final prefs = await SharedPreferences.getInstance();
        final bgType = prefs.getString('widget_background_type') ?? 'transparent';
        await HomeWidget.saveWidgetData<String>('widget_background_type', bgType);
      } catch (_) {}

      // 1. Filter tasks active for today
      final todayTasks = tasks.where((task) {
        return task.isActiveForDate(DateTime.now(), dayMode);
      }).toList();

      // 2. Map tasks to simple JSON format
      final List<Map<String, dynamic>> list = [];
      for (var task in todayTasks) {
        final child = children.firstWhere(
          (c) => c.uid == task.assignedTo,
          orElse: () => const UserEntity(uid: '', displayName: 'N/A', email: '', role: 'child'),
        );
        
        final status = task.getStatusForDate(todayStr);

        // Filter out tasks approved on a previous day (shown on widget for max 1 day = today)
        if (status == TaskStatus.approved) {
          bool isApprovedToday = false;
          if (task.lastApprovedDate == todayStr) {
            isApprovedToday = true;
          } else if (task.approvedAt != null) {
            final appDate = task.approvedAt!;
            final appDateStr = "${appDate.year}-${appDate.month.toString().padLeft(2, '0')}-${appDate.day.toString().padLeft(2, '0')}";
            if (appDateStr == todayStr) {
              isApprovedToday = true;
            }
          } else if (task.completedAt != null) {
            final compDate = task.completedAt!;
            final compDateStr = "${compDate.year}-${compDate.month.toString().padLeft(2, '0')}-${compDate.day.toString().padLeft(2, '0')}";
            if (compDateStr == todayStr) {
              isApprovedToday = true;
            }
          }
          if (!isApprovedToday) continue;
        }

        String priorityText = '';
        if (task.taskType == 'chore') {
          if (task.priority == 'high') priorityText = 'Vysoká';
          else if (task.priority == 'medium') priorityText = 'Stredná';
          else priorityText = 'Nízka';
        }

        list.add({
          'id': task.id,
          'title': task.title,
          'points': task.points,
          'childName': child.displayName,
          'themeIndex': child.themeIndex ?? AppColors.getDefaultThemeIndexForName(child.displayName, child.avatarUrl),
          'status': status.name,
          'type': task.taskType,
          'dueDate': _getFormattedDueDate(task),
          'priority': task.priority ?? 'medium',
          'priorityText': priorityText,
          'iconKey': task.iconKey ?? '',
        });
      }

      // 3. Save tasks list to preferences and update widgets
      final jsonStr = jsonEncode(list);
      await HomeWidget.saveWidgetData<String>(_tasksJsonKey, jsonStr);
      await HomeWidget.updateWidget(
        name: 'TodoWidgetProvider',
        androidName: 'TodoWidgetProvider',
      );
      await HomeWidget.updateWidget(
        name: 'ParentWidgetProvider',
        androidName: 'ParentWidgetProvider',
      );
    } catch (_) {}
  }
}
