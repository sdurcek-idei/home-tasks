import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/app_themes.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/widgets/floating_island_nav_bar.dart';
import '../../../../core/widgets/app_logo_widget.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/utils/avatar_helper.dart';
import '../../../../core/utils/task_icon_helper.dart';
import '../../../../core/utils/reward_icon_helper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/family_login_screen.dart';
import '../../../../core/services/widget_service.dart';
import '../../../auth/presentation/widgets/avatar_selector.dart';
import '../../../auth/presentation/widgets/avatar_widget.dart';
import '../../../auth/presentation/screens/member_profile_screen.dart';
import 'avatar_creator_screen.dart';
import '../../../tasks/presentation/providers/task_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../tasks/domain/entities/task_entity.dart';
import '../../../tasks/data/datasources/database_service.dart';
import 'package:confetti/confetti.dart';

import 'dart:async';
import '../../../rewards/presentation/providers/rewards_provider.dart';
import '../../../rewards/domain/entities/reward_entity.dart';
import '../../../rewards/domain/entities/reward_request_entity.dart';
import '../../../rewards/presentation/widgets/rewards_section_widget.dart';
import '../../../tasks/presentation/widgets/tasks_section_widget.dart';
import '../../../../core/services/notification_service.dart';
import '../../../book_diary/presentation/providers/book_diary_provider.dart';
import '../../../book_diary/domain/entities/book_entity.dart';
import '../../../book_diary/presentation/screens/book_detail_screen.dart';
import '../../../ai_agent/presentation/widgets/ai_assistant_sheet.dart';
import '../../../../core/utils/print_helper.dart';
import '../../../testing/presentation/providers/test_provider.dart';
import '../../../testing/presentation/providers/creeper_provider.dart';
import '../../../testing/presentation/screens/test_taker_screen.dart';
import '../../../testing/presentation/screens/creeper_game_screen.dart';
import '../../../testing/presentation/screens/pc_literacy_hub_screen.dart';
import '../../../testing/data/models/test_model.dart';
import '../../../testing/data/models/creeper_quest_model.dart';
import '../../../exercise/presentation/providers/exercise_provider.dart';
import '../../../exercise/domain/entities/exercise_entity.dart';
import 'package:url_launcher/url_launcher.dart';

class ChildDashboard extends StatefulWidget {
  const ChildDashboard({super.key});

  @override
  State<ChildDashboard> createState() => _ChildDashboardState();
}

class _ChildDashboardState extends State<ChildDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentIndex = 0;
  int _taskCategoryIndex = 0;
  StreamSubscription<String>? _notificationSubscription;
  String _bookSearchQuery = '';
  final TextEditingController _bookSearchController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  
  late ConfettiController _confettiController;
  Set<String>? _previouslyApprovedIds;
  String? _lastWidgetSyncSignature;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _tabController = TabController(length: 3, vsync: this);
    
    // Subscribe to tasks, rewards, and notifications
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final kid = Provider.of<AuthProvider>(context, listen: false).currentUser;
      if (kid != null) {
        Provider.of<TaskProvider>(context, listen: false).subscribeToTasksForChild(kid.uid);
        
        final rewardsProvider = Provider.of<RewardsProvider>(context, listen: false);
        final familyId = kid.familyId ?? kid.parentId;
        if (familyId != null) {
          rewardsProvider.subscribeToRewards(familyId);
        }
        rewardsProvider.subscribeToRequestsForChild(kid.uid);

        Provider.of<BookDiaryProvider>(context, listen: false).subscribeToBooksForChild(kid.uid);
        Provider.of<ExerciseProvider>(context, listen: false).subscribeToExercises(familyId ?? kid.uid);
        Provider.of<TestProvider>(context, listen: false).loadTestsForChild(kid.familyId ?? kid.uid, kid.uid);
        Provider.of<CreeperProvider>(context, listen: false).loadQuestsForChild(kid.familyId ?? kid.uid, kid.uid);

        // Listen to quick points adjustments
        final notificationService = Provider.of<NotificationService>(context, listen: false);
        notificationService.startListeningToFirestoreNotifications(kid.uid);
        notificationService.subscribeToUserTopic(kid.uid);

        _notificationSubscription = notificationService.notificationStream.listen((msg) {
          if (mounted) {
            _showNotificationDialog(msg);
          }
        });
      }
    });
  }

  void _showClaimHelpDialog(
    BuildContext context,
    TaskEntity duty,
    String childId,
    String dateStr,
    LanguageProvider langProvider,
    TaskProvider taskProvider,
  ) {
    final noteController = TextEditingController();
    final isSk = langProvider.languageCode == 'sk';
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    String? selectedPhotoUrl;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              scrollable: true,
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
              ),
              title: Row(
                children: [
                  const Icon(Icons.cleaning_services_rounded, color: Colors.teal, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      duty.title,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : AppColors.textDark),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSk
                        ? "Odklikať vykonanú výpomoc a poslať rodičovi na schválenie (+${duty.points} b)."
                        : "Submit completed help for parent review (+${duty.points} pts).",
                    style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.grey.shade700),
                  ),
                  const SizedBox(height: 16),
                  if (duty.requiresPhotoProof) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.purple.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.camera_alt, color: Colors.purple.shade700, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                isSk ? "Vyžaduje sa fotodôkaz" : "Photo proof required",
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple.shade900, fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (selectedPhotoUrl != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                selectedPhotoUrl!,
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.check_circle, color: Colors.green, size: 40),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          ElevatedButton.icon(
                            onPressed: () async {
                              final picker = ImagePicker();
                              if (AppConfig.useMockData) {
                                setDialogState(() {
                                  selectedPhotoUrl = 'https://images.unsplash.com/photo-1517646287270-a5a9ca602e5c?auto=format&fit=crop&q=80&w=600';
                                });
                              } else {
                                final XFile? picked = await picker.pickImage(source: ImageSource.camera, maxWidth: 600, maxHeight: 600, imageQuality: 70);
                                if (picked != null) {
                                  final bytes = await picked.readAsBytes();
                                  setDialogState(() {
                                    selectedPhotoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
                                  });
                                }
                              }
                            },
                            icon: const Icon(Icons.add_a_photo, size: 16),
                            label: Text(
                              selectedPhotoUrl == null
                                  ? (isSk ? "Odfotiť výpomoc 📷" : "Take photo 📷")
                                  : (isSk ? "Zmeniť fotku 📷" : "Change photo 📷"),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple.shade700,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      labelText: isSk ? "Čo a kedy si spravil/a? (nepovinné)" : "What & when did you do? (optional)",
                      hintText: isSk ? "napr. Vyniesol/la som plasty o 16:30" : "e.g., Took out trash at 16:30",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(isSk ? "Zrušiť" : "Cancel", style: const TextStyle(color: Colors.grey)),
                ),
                ElevatedButton.icon(
                  onPressed: (duty.requiresPhotoProof && selectedPhotoUrl == null)
                      ? null
                      : () async {
                          Navigator.of(dialogCtx).pop();
                          await taskProvider.claimAndCompleteDuty(
                            duty.id,
                            childId,
                            note: noteController.text.trim(),
                            proofImageUrl: selectedPhotoUrl,
                            dateStr: dateStr,
                          );
                          if (context.mounted) {
                            final kid = Provider.of<AuthProvider>(context, listen: false).currentUser;
                            if (kid != null) {
                              _sendNotificationToParent(
                                context: context,
                                kid: kid,
                                titleSk: "Domáca výpomoc na schválenie 🧹",
                                titleEn: "Household Help for approval 🧹",
                                bodySk: "${kid.displayName} splnil(a) výpomoc: ${duty.title}",
                                bodyEn: "${kid.displayName} completed help: ${duty.title}",
                              );
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isSk ? "Výpomoc bola odoslaná rodičovi na schválenie! 🧹🚀" : "Submitted for parent approval! 🧹🚀"),
                                backgroundColor: Colors.teal.shade700,
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: Text(isSk ? "Odoslať rodičovi" : "Send to Parent"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _tabController.dispose();
    _notificationSubscription?.cancel();
    _bookSearchController.dispose();
    try {
      Provider.of<NotificationService>(context, listen: false).stopListeningToFirestoreNotifications();
    } catch (_) {}
    super.dispose();
  }

  void _showApprovalCelebrationDialog(BuildContext context, TaskEntity task) {
    final isSk = Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk';
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Center(
            child: Text(
              isSk ? "Skvelá práca! 🎉" : "Great job! 🎉",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.purple),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.stars_rounded, color: Colors.amber, size: 80),
              const SizedBox(height: 16),
              Text(
                isSk 
                    ? "Tvoja úloha '${task.title}' bola schválená rodičom!"
                    : "Your task '${task.title}' was approved by your parent!",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              Text(
                isSk ? "+${task.points} bodov pripísaných!" : "+${task.points} points rewarded!",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(isSk ? "Super!" : "Awesome!"),
            ),
          ],
        );
      },
    );
  }

  void _showChangeAvatarDialog(BuildContext context, AuthProvider authProvider, String Function(String) t) {
    String selectedUrl = authProvider.currentUser?.avatarUrl ?? '';
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final kid = authProvider.currentUser;
    final kidColor = AppColors.getThemeColorByIndex(
      kid?.themeIndex,
      displayName: kid?.displayName,
      avatarUrl: kid?.avatarUrl,
    );
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
              ),
              title: Text(
                t('change_avatar_title'),
                style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarSelector(
                      selectedAvatarUrl: selectedUrl,
                      onAvatarSelected: (url) {
                        setDialogState(() {
                          selectedUrl = url;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const AvatarCreatorScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.palette_rounded),
                      label: Text(t('avatar_customizer_btn')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kidColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(t('select_btn'), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    await authProvider.updateAvatar(selectedUrl);
                    if (mounted) {
                      if (authProvider.errorMessage != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(authProvider.errorMessage!), backgroundColor: Colors.redAccent),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kidColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(t('save_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showThemeShopDialog(BuildContext context, AuthProvider authProvider, KidThemeData currentTheme) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final kid = authProvider.currentUser;
    final kidColor = AppColors.getThemeColorByIndex(
      kid?.themeIndex,
      displayName: kid?.displayName,
      avatarUrl: kid?.avatarUrl,
    );
    final isSk = langProvider.languageCode == 'sk';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
          ),
          title: Row(
            children: [
              const Text("🎨 ", style: TextStyle(fontSize: 24)),
              Expanded(
                child: Text(
                  isSk ? "Témy vzhľadu" : "App Themes",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : AppColors.textDark),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : AppColors.textDark),
              ),
            ],
          ),
          content: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? kidColor.withOpacity(0.15) : kidColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kidColor.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.palette_rounded, size: 54, color: kidColor),
                const SizedBox(height: 12),
                Text(
                  isSk ? "Čoskoro dostupné! 🎨" : "Coming Soon! 🎨",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.parentPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  isSk
                      ? "Pripravujeme pre vás nové krásne témy a možnosti úpravy vzhľadu aplikácie. Sledujte aktualizácie v aplikácii! 🚀✨"
                      : "New themes and app appearance customization options are currently under preparation. Stay tuned! 🚀✨",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.parentPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              ),
              child: Text(
                isSk ? "Rozumiem 👍" : "Got it 👍",
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildThemeToggle(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => themeProvider.setDarkMode(false),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Opacity(
                opacity: !isDark ? 1.0 : 0.4,
                child: const Text("☀️", style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => themeProvider.setDarkMode(true),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Opacity(
                opacity: isDark ? 1.0 : 0.4,
                child: const Text("🌙", style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageToggle(BuildContext context, LanguageProvider langProvider) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => langProvider.setLanguage('sk'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Opacity(
                opacity: langProvider.languageCode == 'sk' ? 1.0 : 0.4,
                child: const Text("🇸🇰", style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => langProvider.setLanguage('en'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Opacity(
                opacity: langProvider.languageCode == 'en' ? 1.0 : 0.4,
                child: const Text("🇬🇧", style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final t = langProvider.translate;
    final kid = authProvider.currentUser;

    if (kid != null) {
      final todayStr = DatabaseService.getTodayDateString();
      final todayApprovedTasks = taskProvider.tasks
          .where((t) => t.getStatusForDate(todayStr) == TaskStatus.approved)
          .toList();
      final todayApprovedIds = todayApprovedTasks.map((t) => t.id).toSet();

      if (!taskProvider.isLoading) {
        if (_previouslyApprovedIds == null) {
          _previouslyApprovedIds = todayApprovedIds;
        } else {
          final newlyApprovedIds = todayApprovedIds.difference(_previouslyApprovedIds!);
          if (newlyApprovedIds.isNotEmpty) {
            _previouslyApprovedIds = todayApprovedIds;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _confettiController.play();
                try {
                  final newlyApprovedTask = todayApprovedTasks.firstWhere((t) => newlyApprovedIds.contains(t.id));
                  _showApprovalCelebrationDialog(context, newlyApprovedTask);
                } catch (_) {}
              }
            });
          } else {
            _previouslyApprovedIds = todayApprovedIds;
          }
        }

        // Keep Android Home Screen widget synced for child
        final familyId = kid.familyId ?? kid.parentId ?? kid.uid;
        final dayMode = authProvider.getDayModeForChild(kid.uid);
        final syncSig =
            "$familyId|$dayMode|${kid.uid}:${kid.themeIndex}|${taskProvider.tasks.map((t) => '${t.id}:${t.getStatusForDate(todayStr).name}:${t.title}:${t.points}').join(',')}";
        if (_lastWidgetSyncSignature != syncSig) {
          _lastWidgetSyncSignature = syncSig;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              WidgetService.updateWidgetTasks(taskProvider.tasks, [kid], dayMode, familyId);
            }
          });
        }
      }
    }

    if (kid == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final kidGradient = AppColors.getThemeGradientByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );
    final kidColor = AppColors.getThemeColorByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );

    final childMode = authProvider.getDayModeForChild(kid.uid);
    final isBabyMode = childMode == 'baby';
    final isKindergartenMode = childMode == 'kindergarten';

    if (isBabyMode) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
        appBar: AppBar(
          titleSpacing: 12,
          title: Row(
            children: [
              AvatarWidget(avatarUrl: kid.avatarUrl, radius: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "${t('hi_kid')}${kid.displayName}! 👶",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          flexibleSpace: Container(decoration: BoxDecoration(gradient: kidGradient)),
          actions: [
            _buildThemeToggle(context),
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              onPressed: () async {
                await authProvider.logout();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const FamilyLoginScreen()),
                    (route) => false,
                  );
                }
              },
              tooltip: t('switch_profile_tooltip'),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: isDark ? Colors.white.withOpacity(0.14) : Colors.pink.shade100),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('👶💕', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 16),
                  Text(
                    'Režim Nemluvňa',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${kid.displayName} je ešte maličká – zatiaľ nemá žiadne úlohy ani body. Keď vyrastie do škôlky alebo školy, rodič jej prepne režim.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white70 : const Color(0xFF64748B),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Clamp tab index when in simplified 3-tab Kindergarten mode (0: Tasks, 1: Rewards, 2: Workout)
    final safeIndex = isKindergartenMode ? (_currentIndex > 2 ? 0 : _currentIndex) : _currentIndex;

    return Scaffold(
      extendBody: true,
      backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => MemberProfileScreen(member: kid)),
                );
              },
              child: AvatarWidget(
                avatarUrl: kid.avatarUrl,
                radius: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "${t('hi_kid')}${kid.displayName}! 👋",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            const AppLogoWidget(size: 28),
          ],
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: kidGradient,
          ),
        ),
        actions: [
          _buildThemeToggle(context),
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MemberProfileScreen(member: kid)),
              );
            },
            tooltip: "Profil a nastavenia",
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: () async {
              await authProvider.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const FamilyLoginScreen()),
                  (route) => false,
                );
              }
            },
            tooltip: t('switch_profile_tooltip'),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async {
          await authProvider.reloadCurrentUser();
          if (kid != null) {
            await Provider.of<TestProvider>(context, listen: false)
                .loadTestsForChild(kid.familyId ?? kid.uid, kid.uid);
          }
        },
        child: Column(
          children: [
            // Score Board Banner
            _buildScoreBoard(context, kid, t),
            _buildChildFamilyModeBanner(context, authProvider, t),
            const SizedBox(height: 12),

            // Main Content Selection
            Expanded(
              child: isKindergartenMode
                  ? (safeIndex == 0
                      ? TasksSectionWidget(isParentView: false, selectedChild: kid)
                      : (safeIndex == 1
                          ? _buildChildRewardsSection(context, kid, t)
                          : _buildChildExerciseSection(context, kid, t)))
                  : (safeIndex == 0
                      ? TasksSectionWidget(isParentView: false, selectedChild: kid)
                      : (safeIndex == 1
                          ? _buildChildTestsSection(context, kid, t)
                          : (safeIndex == 2
                              ? _buildChildRewardsSection(context, kid, t)
                              : (safeIndex == 3
                                  ? _buildBookDiarySection(context, kid, t)
                                  : _buildChildExerciseSection(context, kid, t))))),
            ),
          ],
        ),
      ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.amber,
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: (!isKindergartenMode && safeIndex == 3)
          ? FloatingActionButton.extended(
              onPressed: () => _showAddEditBookDialog(context, kid, t),
              backgroundColor: kidColor,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text(
                t('add_book_title'),
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
            )
          : null,
      bottomNavigationBar: FloatingIslandNavBar(
        currentIndex: safeIndex,
        isDark: isDark,
        activePillGradient: kidGradient,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: isKindergartenMode
            ? [
                FloatingNavItem(
                  icon: Icons.playlist_add_check_rounded,
                  label: t('tab_todo'),
                ),
                FloatingNavItem(
                  icon: Icons.card_giftcard_rounded,
                  label: t('tab_rewards'),
                ),
                FloatingNavItem(
                  icon: Icons.fitness_center_rounded,
                  label: langProvider.languageCode == 'sk' ? 'Rozcvička' : 'Workout',
                ),
              ]
            : [
                FloatingNavItem(
                  icon: Icons.playlist_add_check_rounded,
                  label: t('tab_todo'),
                ),
                FloatingNavItem(
                  icon: Icons.school_rounded,
                  label: langProvider.languageCode == 'sk' ? 'Testy' : 'Tests',
                ),
                FloatingNavItem(
                  icon: Icons.card_giftcard_rounded,
                  label: t('tab_rewards'),
                ),
                FloatingNavItem(
                  icon: Icons.menu_book_rounded,
                  label: t('book_diary_title'),
                ),
                FloatingNavItem(
                  icon: Icons.fitness_center_rounded,
                  label: langProvider.languageCode == 'sk' ? 'Rozcvička' : 'Workout',
                ),
              ],
      ),
    );
  }

  void _sendNotificationToParent({
    required BuildContext context,
    required UserEntity kid,
    required String titleSk,
    required String titleEn,
    required String bodySk,
    required String bodyEn,
  }) {
    if (kid.parentId == null) return;
    try {
      final langProvider = Provider.of<LanguageProvider>(context, listen: false);
      final isSk = langProvider.languageCode == 'sk';
      final title = isSk ? titleSk : titleEn;
      final body = isSk ? bodySk : bodyEn;
      
      Provider.of<NotificationService>(context, listen: false).triggerNotification(
        title: title,
        body: body,
        recipientId: kid.parentId!,
      );
    } catch (e) {
      debugPrint("Failed to send notification: $e");
    }
  }

  void _showNotificationDialog(String message) {
    final parts = message.split(': ');
    final title = parts.isNotEmpty ? parts[0] : 'Upozornenie';
    final body = parts.length > 1 ? parts.sublist(1).join(': ') : message;
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: isDark ? Border.all(color: Colors.white.withOpacity(0.14)) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.orange.withOpacity(0.18) : Colors.orange.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.star_rounded, color: Colors.orange, size: 48),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: isDark ? Colors.white : AppColors.textDark),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: isDark ? Colors.white70 : AppColors.textLight, height: 1.4),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.childPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Super! 🎉', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChildRewardsSection(BuildContext context, UserEntity kid, String Function(String) t) {
    return RewardsSectionWidget(
      currentUser: kid,
      isParent: false,
      showParentPointsAdminBar: false,
    );
  }

  Widget _buildChildRewardsStore(BuildContext context, RewardsProvider rewardsProvider, UserEntity kid, String Function(String) t) {
    final rewardsList = rewardsProvider.rewards;

    if (rewardsList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.card_giftcard_rounded, size: 64, color: AppColors.childPrimary.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text(
              t('no_chores_review'),
              style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: rewardsList.length,
      itemBuilder: (context, index) {
        final reward = rewardsList[index];

        return Card(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                RewardIconHelper.buildModernRewardIconBadge(reward.iconKey, title: reward.title, size: 48, iconSize: 24),
                const SizedBox(width: 14),
                // Points required bubble
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.kidsYellow, Color(0xFFFFB74D)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.amber.withOpacity(0.2), blurRadius: 6, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Text(
                    "${reward.pointsRequired}",
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Title and details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              reward.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (reward.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          reward.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                      if (reward.isShared) ...[
                        const SizedBox(height: 8),
                        // Display shared badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.blue.shade100, width: 0.5),
                          ),
                          child: Text(
                            t('shared_reward_label'),
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Progress bar
                        Builder(
                          builder: (context) {
                            final totalContributed = reward.contributions.values.fold(0, (sum, val) => sum + val);
                            final percent = (totalContributed / reward.pointsRequired).clamp(0.0, 1.0);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: percent.toDouble(),
                                    backgroundColor: Colors.grey.shade100,
                                    color: AppColors.childPrimary,
                                    minHeight: 8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "${t('contributed_so_far')}: $totalContributed / ${reward.pointsRequired} ${t('points_short')}",
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textLight),
                                    ),
                                    Text(
                                      "${(percent * 100).toInt()}%",
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.childPrimary),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          }
                        ),
                        if (reward.contributions.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Builder(
                            builder: (context) {
                              final authProvider = Provider.of<AuthProvider>(context, listen: false);
                              final contributionTexts = reward.contributions.entries.map((e) {
                                final contributor = authProvider.children.firstWhere(
                                  (c) => c.uid == e.key,
                                  orElse: () => kid.uid == e.key ? kid : UserEntity(uid: e.key, email: '', displayName: e.key, role: 'child'),
                                );
                                return "${contributor.displayName} (${e.value} ${t('points_short')})";
                              }).join(', ');
                              return Text(
                                "${t('contributed_by')} $contributionTexts",
                                style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontStyle: FontStyle.italic),
                              );
                            }
                          ),
                        ],
                      ]
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Actions
                Builder(
                  builder: (context) {
                    if (reward.isShared) {
                      final totalContributed = reward.contributions.values.fold(0, (sum, val) => sum + val);
                      final isFullyFunded = totalContributed >= reward.pointsRequired;
                      if (isFullyFunded) {
                        return ElevatedButton(
                          onPressed: null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade100,
                            disabledBackgroundColor: Colors.grey.shade100,
                            disabledForegroundColor: AppColors.textLight.withOpacity(0.6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          child: Text(
                            t('status_pending'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        );
                      } else {
                        final remaining = reward.pointsRequired - totalContributed;
                        return ElevatedButton(
                          onPressed: kid.points > 0
                              ? () => _showContributionDialog(context, reward, kid, remaining, rewardsProvider, t)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.childPrimary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.grey.shade100,
                            disabledForegroundColor: AppColors.textLight.withOpacity(0.6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          child: Text(
                            t('contribute_btn'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        );
                      }
                    } else {
                      final canRedeem = kid.points >= reward.pointsRequired;
                      return ElevatedButton(
                        onPressed: canRedeem
                            ? () {
                                rewardsProvider.requestReward(
                                  reward.id,
                                  reward.title,
                                  kid.uid,
                                  kid.displayName,
                                  reward.pointsRequired,
                                  familyId: kid.familyId,
                                ).then((_) {
                                  if (context.mounted) {
                                    _sendNotificationToParent(
                                      context: context,
                                      kid: kid,
                                      titleSk: "Žiadosť o odmenu 🎁",
                                      titleEn: "Reward request 🎁",
                                      bodySk: "${kid.displayName} žiada o odmenu: ${reward.title}",
                                      bodyEn: "${kid.displayName} requested reward: ${reward.title}",
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(t('reward_requested_success')),
                                        backgroundColor: AppColors.completed,
                                      ),
                                    );
                                  }
                                });
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.childPrimary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade100,
                          disabledForegroundColor: AppColors.textLight.withOpacity(0.6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        child: Text(
                          canRedeem ? t('redeem_btn') : t('not_enough_points'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      );
                    }
                  }
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showContributionDialog(
    BuildContext context,
    RewardEntity reward,
    UserEntity kid,
    int remainingNeeded,
    RewardsProvider rewardsProvider,
    String Function(String) t,
  ) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(t('contribute_dialog_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "${t('my_total_score')}: ${kid.points} ${t('stars_unit')}",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.childPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  "${t('contributed_so_far')}: ${reward.pointsRequired - remainingNeeded} / ${reward.pointsRequired}",
                  style: const TextStyle(color: AppColors.textLight),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: t('contribute_amount_label'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixText: t('points_short'),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return t('contribute_amount_label');
                    final pts = int.tryParse(val);
                    if (pts == null || pts <= 0) return t('contribute_amount_label');
                    if (pts > kid.points) return t('not_enough_points');
                    if (pts > remainingNeeded) return "${t('contributed_so_far')}: max $remainingNeeded";
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t('cancel_btn')),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final pts = int.parse(controller.text.trim());
                  Navigator.of(dialogContext).pop();
                  
                  await rewardsProvider.contributeToReward(
                    reward.id,
                    kid.uid,
                    kid.displayName,
                    pts,
                  );

                  if (context.mounted) {
                    _sendNotificationToParent(
                      context: context,
                      kid: kid,
                      titleSk: "Príspevok na odmenu 👥",
                      titleEn: "Contribution to reward 👥",
                      bodySk: "${kid.displayName} prispel(a) $pts bodov na spoločnú odmenu: ${reward.title}",
                      bodyEn: "${kid.displayName} contributed $pts points to shared reward: ${reward.title}",
                    );
                    final authProvider = Provider.of<AuthProvider>(context, listen: false);
                    await authProvider.reloadCurrentUser();
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(t('quick_points_added')),
                        backgroundColor: AppColors.completed,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.childPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t('contribute_btn')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildChildRequestsList(BuildContext context, RewardsProvider rewardsProvider, String Function(String) t) {
    final list = rewardsProvider.requests;
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, size: 64, color: AppColors.childPrimary.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text(
              langProvider.languageCode == 'sk' ? 'Zatiaľ nemáš žiadne žiadosti' : 'No requests yet',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final req = list[index];

        Color statusColor;
        String statusText;
        IconData statusIcon;
        switch (req.status) {
          case 'pending':
            statusColor = AppColors.pending;
            statusText = t('status_pending');
            statusIcon = Icons.hourglass_empty;
            break;
          case 'approved':
            statusColor = AppColors.approved;
            statusText = t('status_approved');
            statusIcon = Icons.check_circle_outline;
            break;
          case 'rejected':
            statusColor = Colors.red;
            statusText = langProvider.languageCode == 'sk' ? 'Zamietnuté' : 'Rejected';
            statusIcon = Icons.highlight_off;
            break;
          default:
            statusColor = Colors.grey;
            statusText = req.status;
            statusIcon = Icons.info_outline;
        }

        return Card(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: req.status == 'approved' 
                  ? AppColors.approved.withOpacity(0.2) 
                  : (req.status == 'rejected' ? Colors.red.withOpacity(0.2) : Colors.grey.shade100),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        req.rewardTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            "${req.points} ${t('points_short')}",
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textLight, fontSize: 13),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "•  ${req.requestedAt.day}.${req.requestedAt.month}.${req.requestedAt.year}",
                            style: const TextStyle(color: AppColors.textLight, fontSize: 12),
                          ),
                        ],
                      ),
                      if (req.status == 'rejected' && req.rejectionReason != null && req.rejectionReason!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          "${t('reject_reason_label')}: ${req.rejectionReason}",
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScoreBoard(BuildContext context, UserEntity kid, String Function(String) t) {
    final themeGradient = AppColors.getThemeGradientByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );
    final themeColor = AppColors.getThemeColorByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: themeGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: themeColor.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('my_total_score'),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    "${kid.points}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    t('stars_unit'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStreakBadge(kid, () => _showStreakDialog(context, Provider.of<AuthProvider>(context, listen: false), t)),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.star_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreakBadge(UserEntity kid, VoidCallback onTap) {
    String emoji = "🔥";
    
    switch (kid.activeStreakTheme) {
      case 'lightning':
        emoji = "⚡";
        break;
      case 'stitch':
        emoji = "👾";
        break;
      case 'minecraft':
        emoji = "⛏️";
        break;
      case 'dragon':
        emoji = "🐉";
        break;
      case 'flame':
      default:
        emoji = "🔥";
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white30, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 6),
            Text(
              "${kid.streakCount}",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStreakDialog(BuildContext context, AuthProvider authProvider, String Function(String) t) {
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final currentKid = authProvider.currentUser!;
            
            final themes = [
              {'id': 'flame', 'name': t('streak_theme_flame'), 'emoji': '🔥', 'cost': 0},
              {'id': 'lightning', 'name': t('streak_theme_lightning'), 'emoji': '⚡', 'cost': 100},
              {'id': 'stitch', 'name': t('streak_theme_stitch'), 'emoji': '👾', 'cost': 150},
              {'id': 'minecraft', 'name': t('streak_theme_minecraft'), 'emoji': '⛏️', 'cost': 200},
              {'id': 'dragon', 'name': t('streak_theme_dragon'), 'emoji': '🐉', 'cost': 250},
            ];

            final activeEmoji = themes.firstWhere(
              (t) => t['id'] == currentKid.activeStreakTheme,
              orElse: () => themes.first,
            )['emoji'] as String;

            final kidColor = AppColors.getThemeColorByIndex(
              currentKid.themeIndex,
              displayName: currentKid.displayName,
              avatarUrl: currentKid.avatarUrl,
            );
            final textColor = isDark ? Colors.white : AppColors.textDark;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      t('streak_details_title'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: kidColor.withOpacity(0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            activeEmoji,
                            style: const TextStyle(fontSize: 32),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('streak_current'),
                              style: TextStyle(color: isDark ? Colors.white60 : Colors.grey, fontSize: 13),
                            ),
                            Text(
                              "${currentKid.streakCount} ${t('streak_days')}",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      t('streak_shop_title'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: themes.length,
                        itemBuilder: (context, index) {
                          final theme = themes[index];
                          final themeId = theme['id'] as String;
                          final themeName = theme['name'] as String;
                          final themeEmoji = theme['emoji'] as String;
                          final cost = theme['cost'] as int;
                          
                          final isUnlocked = currentKid.unlockedStreakThemes.contains(themeId);
                          final isActive = currentKid.activeStreakTheme == themeId;
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? kidColor.withOpacity(isDark ? 0.18 : 0.08)
                                  : (isDark ? const Color(0xFF0F172A) : Colors.grey[50]),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isActive
                                    ? kidColor
                                    : (isDark ? Colors.white.withOpacity(0.12) : Colors.transparent),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  themeEmoji,
                                  style: const TextStyle(fontSize: 28),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        themeName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: textColor,
                                        ),
                                      ),
                                      if (!isUnlocked)
                                        Text(
                                          "$cost b",
                                          style: TextStyle(
                                            color: isDark ? Colors.amber.shade300 : Colors.orange[700],
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (isActive)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: kidColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      t('streak_btn_active'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  )
                                else if (isUnlocked)
                                  TextButton(
                                    onPressed: () async {
                                      try {
                                        await Provider.of<TaskProvider>(context, listen: false)
                                            .setActiveStreakTheme(currentKid.uid, themeId);
                                        await authProvider.reloadCurrentUser();
                                        if (context.mounted) setState(() {});
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(e.toString())),
                                          );
                                        }
                                      }
                                    },
                                    child: Text(
                                      t('streak_btn_activate'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: kidColor,
                                      ),
                                    ),
                                  )
                                else
                                  ElevatedButton(
                                    onPressed: currentKid.points < cost
                                        ? null
                                        : () {
                                            _showUnlockThemeConfirmationDialog(
                                              context,
                                              currentKid,
                                              themeName,
                                              themeEmoji,
                                              themeId,
                                              cost,
                                              t,
                                              authProvider,
                                              setState,
                                            );
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: kidColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      t('streak_btn_unlock'),
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChildFamilyModeBanner(BuildContext context, AuthProvider auth, String Function(String) t) {
    final resolvedMode = auth.getDayModeForChild(auth.currentUser?.uid);
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isSk = langProvider.languageCode == 'sk';

    MaterialColor themeColor;
    IconData icon;
    String title;
    String message;

    if (resolvedMode == 'school') {
      themeColor = Colors.blue;
      icon = Icons.school_rounded;
      title = isSk ? "Školský režim 🏫" : "School Mode 🏫";
      message = isSk ? "Dnes ťa čakajú školské a každodenné úlohy." : "You have school and everyday tasks today.";
    } else if (resolvedMode == 'kindergarten') {
      themeColor = Colors.green;
      icon = Icons.toys_rounded;
      title = isSk ? "Režim Škôlka 🧸" : "Kindergarten Mode 🧸";
      message = isSk ? "Zjednodušený režim: jednoduché úlohy, odmeny a rozcvička!" : "Simplified mode: easy tasks, rewards & workout!";
    } else if (resolvedMode == 'vacation') {
      themeColor = Colors.orange;
      icon = Icons.sunny;
      title = isSk ? "Prázdniny a víkend ☀️" : "Vacation & Weekend ☀️";
      message = isSk ? "Uži si prázdninový režim. Dnes len víkendové úlohy!" : "Enjoy the vacation mode. Only weekend tasks today!";
    } else { // sick
      themeColor = Colors.teal;
      icon = Icons.sick_rounded;
      title = isSk ? "Režim lekár / Choroba 🤒" : "Doctor / Sick Day 🤒";
      message = isSk ? "Dnes máš voľno, aby si si oddýchol a uzdravil sa!" : "You have a day off today to rest and get well!";
    }
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: themeColor.withOpacity(isDark ? 0.45 : 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: themeColor.withOpacity(isDark ? 0.2 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isDark ? themeColor.shade300 : themeColor.shade700,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isDark ? Colors.white : themeColor.shade900,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDutiesList(
    BuildContext context,
    List<TaskEntity> duties,
    String childId,
    String selectedDateStr,
    LanguageProvider langProvider,
    TaskProvider taskProvider,
  ) {
    final isSk = langProvider.languageCode == 'sk';

    if (duties.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cleaning_services_rounded, size: 64, color: Colors.teal.shade200),
              const SizedBox(height: 16),
              Text(
                isSk ? "Žiadna domáca výpomoc" : "No household help",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
              ),
              const SizedBox(height: 8),
              Text(
                isSk
                    ? "Rodičia zatiaľ nepridali žiadnu otvorenú výpomoc. Skús neskôr! 🧹"
                    : "Parents haven't added any open help tasks yet. Check back later! 🧹",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: duties.length,
      itemBuilder: (context, index) {
        final duty = duties[index];
        final childSubmissions = duty.getDutySubmissionsForDate(selectedDateStr).where((s) => s.childId == childId).toList();
        final pendingChildSubs = childSubmissions.where((s) => s.status == 'pending').toList();
        final approvedChildSubs = childSubmissions.where((s) => s.status == 'approved').toList();

        String statusText;
        Color statusBgColor;
        Color statusTextColor;
        if (pendingChildSubs.isNotEmpty) {
          statusText = isSk ? "Čaká na schválenie (${pendingChildSubs.length}) ⏳" : "Awaiting review (${pendingChildSubs.length}) ⏳";
          statusBgColor = Colors.orange.shade50;
          statusTextColor = Colors.orange.shade800;
        } else if (approvedChildSubs.isNotEmpty) {
          statusText = isSk ? "Schválené (${approvedChildSubs.length}) ✅" : "Approved (${approvedChildSubs.length}) ✅";
          statusBgColor = Colors.green.shade50;
          statusTextColor = Colors.green.shade800;
        } else {
          statusText = isSk ? "Dostupná výpomoc 🧹" : "Available help 🧹";
          statusBgColor = Colors.teal.shade50;
          statusTextColor = Colors.teal.shade800;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.cleaning_services_rounded, color: Colors.teal, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            duty.title,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
                          ),
                          if (duty.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              duty.description,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Text(
                        "+${duty.points} b",
                        style: TextStyle(color: Colors.amber.shade900, fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                if (childSubmissions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...childSubmissions.map((sub) {
                    final isPending = sub.status == 'pending';
                    final isApproved = sub.status == 'approved';
                    return Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isPending ? Colors.orange.shade50 : (isApproved ? Colors.green.shade50 : Colors.red.shade50),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Text(
                            isPending
                                ? (isSk ? "⏳ Poslané na schválenie" : "⏳ Sent for review")
                                : (isApproved ? (isSk ? "✅ Schválené (+${sub.points} b)" : "✅ Approved (+${sub.points} pts)") : (isSk ? "❌ Zamietnuté" : "❌ Rejected")),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isPending ? Colors.orange.shade900 : (isApproved ? Colors.green.shade900 : Colors.red.shade900),
                            ),
                          ),
                          if (sub.note != null && sub.note!.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "📝 \"${sub.note}\"",
                                style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusBgColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                statusText,
                                style: TextStyle(color: statusTextColor, fontWeight: FontWeight.bold, fontSize: 11),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (duty.requiresPhotoProof) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.camera_alt, size: 10, color: Colors.purple.shade700),
                                  const SizedBox(width: 2),
                                  Text(
                                    isSk ? "Fotka" : "Photo",
                                    style: TextStyle(color: Colors.purple.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: ElevatedButton.icon(
                        onPressed: () => _showClaimHelpDialog(
                          context,
                          duty,
                          childId,
                          selectedDateStr,
                          langProvider,
                          taskProvider,
                        ),
                        icon: Icon(childSubmissions.isEmpty ? Icons.check_circle_outline_rounded : Icons.refresh_rounded, size: 16),
                        label: Text(
                          childSubmissions.isEmpty
                              ? (isSk ? "Spravil/a som to! 🚀" : "I did this! 🚀")
                              : (isSk ? "Odkliknúť znova 🔄" : "Claim again 🔄"),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: childSubmissions.isEmpty ? Colors.teal.shade700 : Colors.indigo.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChoresList(BuildContext context, List<TaskEntity> chores, TaskStatus filter, String selectedDateStr, String Function(String) t) {
    if (chores.isEmpty) {
      String message = "";
      IconData icon = Icons.check_circle_outline;
      switch (filter) {
        case TaskStatus.pending:
          message = t('no_chores_todo');
          icon = Icons.emoji_emotions_outlined;
          break;
        case TaskStatus.completed:
          message = t('no_chores_review');
          icon = Icons.rate_review_outlined;
          break;
        case TaskStatus.approved:
          message = t('no_chores_done');
          icon = Icons.star_border_rounded;
          break;
        case TaskStatus.rejected:
          message = "Žiadne zamietnuté úlohy";
          icon = Icons.cancel_outlined;
          break;
      }

      return SingleChildScrollView(
        child: Column(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 64, color: AppColors.childPrimary.withOpacity(0.4)),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textLight.withOpacity(0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isSk = Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk';

    final morningTasks = chores.where((c) => c.timeOfDay == 'morning' || c.timeOfDay == 'noon').toList();
    final afternoonTasks = chores.where((c) => c.timeOfDay == 'afternoon').toList();
    final anytimeTasks = chores.where((c) => c.timeOfDay == 'any' || (c.timeOfDay != 'morning' && c.timeOfDay != 'noon' && c.timeOfDay != 'afternoon')).toList();

    Widget buildCategorySection(String title, IconData iconData, Color color, List<TaskEntity> tasks) {
      if (tasks.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12.0, bottom: 8.0, left: 4.0),
            child: Row(
              children: [
                Icon(iconData, size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "${tasks.length}",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
          ),
          ...tasks.map((task) => _buildChoreCardForChild(task, selectedDateStr, t)).toList(),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        buildCategorySection(
          isSk ? ' Doobeda' : ' Before noon',
          Icons.wb_twilight_rounded,
          Colors.orange.shade800,
          morningTasks,
        ),
        buildCategorySection(
          isSk ? ' Poobede' : ' Afternoon',
          Icons.wb_sunny_rounded,
          Colors.blue.shade800,
          afternoonTasks,
        ),
        buildCategorySection(
          isSk ? ' Hocikedy' : ' Anytime',
          Icons.access_time_filled_rounded,
          Colors.purple.shade800,
          anytimeTasks,
        ),

      ],
    );
  }

  Widget _buildChoreCardForChild(TaskEntity chore, String selectedDateStr, String Function(String) t) {
    final statusForToday = chore.getStatusForDate(selectedDateStr);
    final cardBgColor = chore.priority == 'high'
        ? const Color(0xFFFFF1F1)
        : chore.priority == 'medium'
            ? const Color(0xFFFFFBEB)
            : const Color(0xFFF0FDF4);

    final borderColor = statusForToday == TaskStatus.completed
        ? AppColors.completed
        : chore.priority == 'high'
            ? Colors.red.shade200
            : chore.priority == 'medium'
                ? Colors.orange.shade200
                : Colors.green.shade200;

    return Card(
      color: cardBgColor,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor, width: statusForToday == TaskStatus.completed ? 2 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // Modern Kid Task Icon Badge
            TaskIconHelper.buildModernIconBadge(chore.iconKey, title: chore.title, size: 48, iconSize: 24),
            const SizedBox(width: 14),

            // Title, Points & Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chore.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.amber.shade300, width: 1),
                        ),
                        child: Text(
                          "+${chore.points} ⭐",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (chore.isMandatory) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 12, color: Colors.red.shade900),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              "⚡ PRIORITNÁ ÚLOHA (-${chore.points} b ak nesplníš)",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.red.shade900,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (chore.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      chore.description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                  // Subtasks Checklist
                  if (chore.subTasks.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...chore.getSubTasksForDate(selectedDateStr).map((sub) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: sub.isCompleted,
                                activeColor: AppColors.childPrimary,
                                onChanged: statusForToday == TaskStatus.pending
                                    ? (val) {
                                        if (val != null) {
                                          Provider.of<TaskProvider>(context, listen: false)
                                              .toggleSubTaskStatus(chore.id, sub.id, val, dateStr: selectedDateStr);
                                        }
                                      }
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sub.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: sub.isCompleted ? Colors.grey : AppColors.textDark,
                                  decoration: sub.isCompleted ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                  if (chore.requiresPhotoProof) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.purple.shade100, width: 0.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt, size: 10, color: Colors.purple.shade700),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              t('requires_photo_label'),
                              style: TextStyle(
                                color: Colors.purple.shade700,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (chore.getProofImageUrlForDate(selectedDateStr) != null) ...[
                    const SizedBox(height: 8),
                    _buildImageThumbnail(context, chore.getProofImageUrlForDate(selectedDateStr)!, t),
                  ],
                ],
              ),
            ),

            // Action Button
            const SizedBox(width: 12),
            _buildChoreAction(context, chore, t),
          ],
        ),
      ),
    );
  }

  Widget _buildChoreAction(BuildContext context, TaskEntity chore, String Function(String) t) {
    final todayStr = DatabaseService.getTodayDateString();
    final statusForToday = chore.getStatusForDate(todayStr);

    if (statusForToday == TaskStatus.pending) {
      final allSubTasksDone = chore.getSubTasksForDate(todayStr).every((sub) => sub.isCompleted);

      return ElevatedButton(
        onPressed: allSubTasksDone
            ? () {
                if (chore.requiresPhotoProof) {
                  _showPhotoProofDialog(context, chore, t);
                } else {
                  Provider.of<TaskProvider>(context, listen: false)
                      .completeTask(chore.id, dateStr: todayStr)
                      .then((_) {
                    _confettiController.play();
                    final kid = Provider.of<AuthProvider>(context, listen: false).currentUser;
                    if (kid != null) {
                      _sendNotificationToParent(
                        context: context,
                        kid: kid,
                        titleSk: "Úloha na schválenie 📋",
                        titleEn: "Task for approval 📋",
                        bodySk: "${kid.displayName} dokončil(a) úlohu: ${chore.title}",
                        bodyEn: "${kid.displayName} completed task: ${chore.title}",
                      );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(t('chore_submitted_success')),
                        backgroundColor: AppColors.completed,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  });
                }
              }
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.childPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: allSubTasksDone ? 2 : 0,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          t('i_did_it_btn'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      );
    } else if (statusForToday == TaskStatus.completed) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.pending.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.hourglass_bottom_rounded,
          color: AppColors.pending,
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.approved.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.done_all_rounded,
          color: AppColors.approved,
        ),
      );
    }
  }

  void _showPhotoProofDialog(BuildContext context, TaskEntity chore, String Function(String) t) {
    final todayStr = DatabaseService.getTodayDateString();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return PhotoProofDialog(
          chore: chore,
          t: t,
          onSubmitted: (String proofUrl) {
            Provider.of<TaskProvider>(context, listen: false)
                .completeTask(chore.id, proofImageUrl: proofUrl, dateStr: todayStr)
                .then((_) {
              _confettiController.play();
              if (context.mounted) {
                final kid = Provider.of<AuthProvider>(context, listen: false).currentUser;
                if (kid != null) {
                  _sendNotificationToParent(
                    context: context,
                    kid: kid,
                    titleSk: "Úloha na schválenie 📋",
                    titleEn: "Task for approval 📋",
                    bodySk: "${kid.displayName} dokončil(a) úlohu: ${chore.title}",
                    bodyEn: "${kid.displayName} completed task: ${chore.title}",
                  );
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t('chore_submitted_success')),
                    backgroundColor: AppColors.completed,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            });
          },
        );
      },
    );
  }

  Widget _buildImageThumbnail(BuildContext context, String imageUrl, String Function(String) t) {
    return GestureDetector(
      onTap: () => _showFullscreenProof(context, imageUrl, t),
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        height: 50,
        width: 75,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _renderImage(imageUrl),
            Container(
              color: Colors.black.withOpacity(0.15),
              child: const Icon(
                Icons.zoom_in_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _renderImage(String imageUrl) {
    if (imageUrl.startsWith('data:image')) {
      try {
        final base64String = imageUrl.split(',').last;
        return Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Center(child: Icon(Icons.broken_image, color: Colors.red, size: 16));
          },
        );
      } catch (e) {
        return const Center(child: Icon(Icons.broken_image, color: Colors.red, size: 16));
      }
    }
    if (imageUrl.startsWith('http')) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        },
        errorBuilder: (context, error, stackTrace) {
          return const Center(child: Icon(Icons.broken_image, color: Colors.red, size: 16));
        },
      );
    } else {
      final file = File(imageUrl.replaceFirst('file://', ''));
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Center(child: Icon(Icons.broken_image, color: Colors.red, size: 16));
          },
        );
      } else {
        return const Center(child: Icon(Icons.broken_image, color: Colors.red, size: 16));
      }
    }
  }

  void _showFullscreenProof(BuildContext context, String imageUrl, String Function(String) t) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.black,
                ),
                clipBehavior: Clip.antiAlias,
                child: _renderImage(imageUrl),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            Positioned(
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  t('proof_preview_title'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUnlockThemeConfirmationDialog(
    BuildContext context,
    UserEntity currentKid,
    String themeName,
    String themeEmoji,
    String themeId,
    int cost,
    String Function(String) t,
    AuthProvider authProvider,
    void Function(void Function()) parentSetState,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            t('confirm_unlock_title'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t('confirm_unlock_msg')
                    .replaceAll('{theme}', themeName)
                    .replaceAll('{cost}', cost.toString()),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 20),
              Text(
                t('confirm_unlock_preview'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              // Interactive Visual Preview
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.kidsYellow, Color(0xFFFFB74D)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(themeEmoji, style: const TextStyle(fontSize: 36)),
                    const SizedBox(width: 10),
                    Text(
                      "${currentKid.streakCount} ${t('streak_days')}",
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        t('confirm_unlock_points_before')
                            .replaceAll('{points}', currentKid.points.toString()),
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ],
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 18),
                  Column(
                    children: [
                      Text(
                        t('confirm_unlock_points_after')
                            .replaceAll('{points}', (currentKid.points - cost).toString()),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceAround,
          actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                t('confirm_unlock_cancel'),
                style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                try {
                  await Provider.of<TaskProvider>(context, listen: false)
                      .unlockStreakTheme(currentKid.uid, themeId, cost);
                  await authProvider.reloadCurrentUser();
                  parentSetState(() {});
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t('streak_unlocked_success'))),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                t('confirm_unlock_confirm'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBookDiarySection(BuildContext context, UserEntity kid, String Function(String) t) {
    final bookDiaryProvider = context.watch<BookDiaryProvider>();
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final kidColor = AppColors.getThemeColorByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );
    final books = bookDiaryProvider.books;

    final filteredBooks = books.where((b) {
      final query = _bookSearchQuery.toLowerCase();
      return b.title.toLowerCase().contains(query) ||
             b.author.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            controller: _bookSearchController,
            style: TextStyle(color: isDark ? Colors.white : AppColors.textDark, fontSize: 14),
            decoration: InputDecoration(
              hintText: '${t('book_title_label')} / ${t('book_author_label')}...',
              hintStyle: TextStyle(color: isDark ? Colors.white54 : AppColors.textLight, fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, color: isDark ? Colors.white60 : AppColors.textLight),
              suffixIcon: _bookSearchQuery.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear_rounded, color: isDark ? Colors.white60 : AppColors.textLight),
                      onPressed: () {
                        setState(() {
                          _bookSearchController.clear();
                          _bookSearchQuery = '';
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: kidColor, width: 1.5),
              ),
            ),
            onChanged: (val) {
              setState(() {
                _bookSearchQuery = val;
              });
            },
          ),
        ),
        Expanded(
          child: bookDiaryProvider.isLoading
              ? Center(child: CircularProgressIndicator(color: kidColor))
              : filteredBooks.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 72,
                              color: kidColor.withOpacity(0.4),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              t('no_books_msg'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white60 : AppColors.textLight.withOpacity(0.8),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                      itemCount: filteredBooks.length,
                      itemBuilder: (context, index) {
                        final book = filteredBooks[index];
                        return _buildBookCard(context, book, kid, t);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildChildExerciseSection(BuildContext context, UserEntity kid, String Function(String) t) {
    final exerciseProvider = context.watch<ExerciseProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final exercises = exerciseProvider.exercises;
    final todayStr = DatabaseService.getTodayDateString();
    final isSk = Provider.of<LanguageProvider>(context).languageCode == 'sk';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            isSk ? '💪 Tvoja rozcvička' : '💪 Your Warm-up',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
        Expanded(
          child: exerciseProvider.isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFF97316)))
              : exercises.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🤸', style: TextStyle(fontSize: 48)),
                            const SizedBox(height: 16),
                            Text(
                              t('exercise_no_items'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 82),
                      itemCount: exercises.length,
                      itemBuilder: (context, index) {
                        final exercise = exercises[index];
                        final completedToday = exercise.completions[kid.uid]?.contains(todayStr) ?? false;
                        final totalCompletions = exercise.completions[kid.uid]?.length ?? 0;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      exercise.title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981).withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.35)),
                                    ),
                                    child: Text(
                                      "+${exercise.points} ⭐",
                                      style: const TextStyle(
                                        color: Color(0xFF10B981),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                exercise.description,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (exercise.videoUrl != null && exercise.videoUrl!.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                InkWell(
                                  onTap: () async {
                                    final uri = Uri.parse(exercise.videoUrl!);
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                                    }
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.play_circle_outline_rounded, color: Colors.redAccent, size: 22),
                                      const SizedBox(width: 6),
                                        Text(
                                          t('exercise_play_video'),
                                          style: const TextStyle(
                                            color: Colors.redAccent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const Divider(height: 32),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      t('exercise_completed_history').replaceAll('{count}', totalCompletions.toString()),
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (completedToday)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF10B981).withOpacity(0.18) : Colors.green.shade50,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isDark ? const Color(0xFF10B981).withOpacity(0.4) : Colors.green.shade200,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.check_circle_rounded, color: isDark ? const Color(0xFF34D399) : Colors.green.shade700, size: 16),
                                            const SizedBox(width: 4),
                                            Text(
                                              isSk ? 'Dnes odcvičené! ✅' : 'Completed today! ✅',
                                              style: TextStyle(
                                                color: isDark ? const Color(0xFF34D399) : Colors.green.shade700,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      ElevatedButton.icon(
                                        icon: const Icon(Icons.done_all_rounded, size: 16, color: Colors.white),
                                        label: Text(t('exercise_btn_complete')),
                                        onPressed: () async {
                                          try {
                                            await Provider.of<ExerciseProvider>(context, listen: false)
                                                .completeExercise(exercise.id, kid.uid, todayStr, exercise.points);
                                            
                                            // Play confetti
                                            _confettiController.play();

                                            // Reload points
                                            if (context.mounted) {
                                              await Provider.of<AuthProvider>(context, listen: false).reloadCurrentUser();
                                            }

                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text(t('exercise_completed_success'))),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text(e.toString())),
                                              );
                                            }
                                          }
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.getThemeColorByIndex(
                                            kid.themeIndex,
                                            displayName: kid.displayName,
                                            avatarUrl: kid.avatarUrl,
                                          ),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          elevation: 2,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                    ),
        ),
      ],
    );
  }

  Widget _buildBookCard(BuildContext context, BookEntity book, UserEntity kid, String Function(String) t) {
    final bool isRequired = book.isRequired;
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isRequired ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                width: 5,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isRequired
                            ? const Color(0xFFEF4444).withOpacity(0.15)
                            : const Color(0xFF10B981).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(isRequired ? '📌' : '📖', style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.author,
                            style: const TextStyle(
                              fontSize: 14,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isRequired
                            ? const Color(0xFFFFEBEE)
                            : const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isRequired
                              ? const Color(0xFFFFCDD2)
                              : const Color(0xFFC8E6C9),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        isRequired ? t('required_badge') : t('optional_badge'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isRequired
                              ? const Color(0xFFC62828)
                              : const Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                    Text(
                      "${book.createdAt.day}.${book.createdAt.month}.${book.createdAt.year}",
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!book.isApproved)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(isDark ? 0.2 : 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withOpacity(0.5)),
                        ),
                        child: Text(
                          '⏳ Čaká na schválenie rodičom',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                          ),
                        ),
                      ),
                    if (book.summaryRequested)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(isDark ? 0.2 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.withOpacity(0.5)),
                        ),
                        child: Text(
                          '📝 Rodič prosí o obsah čítania!${(book.summaryRequestPrompt?.isNotEmpty ?? false) ? '\n${book.summaryRequestPrompt}' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
                          ),
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '📅 Dnes: ${book.todayPagesRead} str. • Spolu: ${book.totalPages > 0 ? '${book.currentPage}/${book.totalPages}' : '${book.totalPagesLogged} str.'}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '✍️ ${book.readingLogs.length} zápisov',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.blueAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (book.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFFAF9F6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          book.notes,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white : AppColors.textDark,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade100),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BookDetailScreen(
                              bookId: book.id,
                              initialBook: book,
                              isParentView: false,
                              readerName: kid.displayName,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded, size: 16),
                      label: Text(
                        book.summaryRequested ? 'Napísať obsah ✍️' : 'Zapísať čítanie',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: book.summaryRequested
                            ? Colors.orange.shade700
                            : AppColors.getThemeColorByIndex(
                                kid.themeIndex,
                                displayName: kid.displayName,
                                avatarUrl: kid.avatarUrl,
                              ),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: t('print_btn'),
                          onPressed: () async {
                            await PrintHelper.printBookEntry(
                              book,
                              kid.displayName,
                              isRequiredLabel: t('required_badge'),
                              isOptionalLabel: t('optional_badge'),
                              printedByLabel: t('score_label') == 'Skóre' ? 'Čitateľ: ' : 'Reader: ',
                              dateLabel: t('score_label') == 'Skóre' ? 'Dátum: ' : 'Date: ',
                            );
                          },
                          icon: Icon(
                            Icons.print_rounded,
                            size: 20,
                            color: isDark ? Colors.white70 : Colors.grey.shade700,
                          ),
                        ),
                        IconButton(
                          tooltip: t('edit_btn'),
                          onPressed: () => _showAddEditBookDialog(context, kid, t, book: book),
                          icon: Icon(
                            Icons.edit_rounded,
                            size: 20,
                            color: AppColors.getThemeColorByIndex(
                              kid.themeIndex,
                              displayName: kid.displayName,
                              avatarUrl: kid.avatarUrl,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: t('delete_btn'),
                          onPressed: () => _showDeleteBookConfirmDialog(context, book.id, t),
                          icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteBookConfirmDialog(BuildContext context, String bookId, String Function(String) t) {
    final isDark = context.read<ThemeProvider>().isDarkMode;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(t('delete_child_title'), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark)),
          content: Text(t('delete_book_confirm'), style: TextStyle(color: isDark ? Colors.white70 : AppColors.textLight)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t('cancel_btn'), style: TextStyle(color: isDark ? Colors.white60 : Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Provider.of<BookDiaryProvider>(context, listen: false).deleteBook(bookId).then((_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t('child_deleted_success')), backgroundColor: AppColors.completed),
                    );
                  }
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t('delete_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showAddEditBookDialog(BuildContext context, UserEntity kid, String Function(String) t, {BookEntity? book}) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: book?.title ?? '');
    final authorController = TextEditingController(text: book?.author ?? '');
    final totalPagesController = TextEditingController(
      text: (book != null && book.totalPages > 0) ? '${book.totalPages}' : '',
    );
    final notesController = TextEditingController(text: book?.notes ?? '');
    bool isRequired = book?.isRequired ?? false;
    final isDark = context.read<ThemeProvider>().isDarkMode;
    final kidColor = AppColors.getThemeColorByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text(
                book == null ? t('add_book_title') : t('edit_book_title'),
                style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: titleController,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                        decoration: InputDecoration(
                          labelText: t('book_title_label'),
                          labelStyle: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: kidColor, width: 1.5),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return t('task_title_required');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: authorController,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                        decoration: InputDecoration(
                          labelText: t('book_author_label'),
                          labelStyle: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: kidColor, width: 1.5),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return t('task_title_required');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t('schedule_type_label') == 'Typ opakovania' ? 'Typ čítania:' : 'Reading Type:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: Text(
                                t('required_badge'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isRequired ? Colors.white : const Color(0xFFC62828),
                                ),
                              ),
                              selected: isRequired,
                              selectedColor: const Color(0xFFE57373),
                              backgroundColor: const Color(0xFFFFEBEE),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              showCheckmark: false,
                              onSelected: (selected) {
                                if (selected) {
                                  setStateDialog(() {
                                    isRequired = true;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: Text(
                                t('optional_badge'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: !isRequired ? Colors.white : const Color(0xFF2E7D32),
                                ),
                              ),
                              selected: !isRequired,
                              selectedColor: const Color(0xFF81C784),
                              backgroundColor: const Color(0xFFE8F5E9),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              showCheckmark: false,
                              onSelected: (selected) {
                                if (selected) {
                                  setStateDialog(() {
                                    isRequired = false;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: totalPagesController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textDark, fontSize: 14),
                        decoration: InputDecoration(
                          labelText: 'Počet strán knihy (voliteľné)',
                          hintText: 'napr. 180',
                          labelStyle: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: kidColor, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: notesController,
                        minLines: 3,
                        maxLines: 6,
                        keyboardType: TextInputType.multiline,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textDark, fontSize: 14),
                        decoration: InputDecoration(
                          labelText: '${t('book_notes_label')} (voliteľné)',
                          labelStyle: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight),
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: kidColor, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    t('cancel_btn'),
                    style: TextStyle(color: isDark ? Colors.white60 : Colors.grey, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(dialogContext).pop();
                      
                      Provider.of<BookDiaryProvider>(context, listen: false)
                          .saveBook(
                        id: book?.id,
                        familyId: kid.familyId ?? '',
                        childId: kid.uid,
                        title: titleController.text.trim(),
                        author: authorController.text.trim(),
                        notes: notesController.text.trim(),
                        isRequired: isRequired,
                        totalPages: int.tryParse(totalPagesController.text.trim()) ?? 0,
                        isApproved: book == null ? false : book.isApproved,
                      )
                          .then((_) {
                        if (book == null) {
                          _sendNotificationToParent(
                            context: context,
                            kid: kid,
                            titleSk: '📚 Nová knižka na schválenie',
                            titleEn: '📚 New book for approval',
                            bodySk: '${kid.displayName} navrhol/a knižku „${titleController.text.trim()}“.',
                            bodyEn: '${kid.displayName} suggested book "${titleController.text.trim()}".',
                          );
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                book == null
                                    ? '📚 Knižka bola pridaná a odoslaná rodičovi na schválenie!'
                                    : t('child_updated_success'),
                              ),
                              backgroundColor: AppColors.completed,
                            ),
                          );
                        }
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kidColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    t('save_btn'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _getSubjectColor(String subject) {
    final sub = subject.toLowerCase();
    if (sub.contains('mat')) return Colors.orange;
    if (sub.contains('slov') || sub.contains('jaz')) return Colors.indigo;
    if (sub.contains('ang') || sub.contains('eng')) return Colors.green;
    if (sub.contains('prv')) return Colors.teal;
    return AppColors.childPrimary;
  }

  IconData _getSubjectIcon(String subject) {
    final sub = subject.toLowerCase();
    if (sub.contains('mat')) return Icons.calculate_rounded;
    if (sub.contains('slov') || sub.contains('jaz')) return Icons.edit_note_rounded;
    if (sub.contains('ang') || sub.contains('eng')) return Icons.translate_rounded;
    if (sub.contains('prv')) return Icons.nature_people_rounded;
    return Icons.school_rounded;
  }

  Widget _buildChildTestsSection(BuildContext context, UserEntity kid, String Function(String) t) {
    final testProvider = context.watch<TestProvider>();
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final kidGradient = AppColors.getThemeGradientByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );
    final pendingTests = testProvider.tests.where((t) => t.childId == kid.uid && t.status == 'pending').toList();
    final completedTests = testProvider.tests.where((t) => t.childId == kid.uid && t.status == 'completed').toList();

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          // Quick banner for PC Školička (Computer Literacy & Keyboard Trainer)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PcLiteracyHubScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  gradient: kidGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.3 : 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    Text('💻', style: TextStyle(fontSize: 26)),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PC Školička – Práca s počítačom',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                          ),
                          Text(
                            'Bezpečnosť na webe, skratky & tréning klávesnice (+body)',
                            style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
              ),
            ),
            child: TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: isDark ? Colors.white70 : const Color(0xFF475569),
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: kidGradient,
              ),
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.pending_actions_rounded, size: 15),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          Provider.of<LanguageProvider>(context).languageCode == 'sk' ? 'Na vyriešenie' : 'Assigned',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.assignment_turned_in_rounded, size: 15),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          Provider.of<LanguageProvider>(context).languageCode == 'sk' ? 'Dokončené' : 'Completed',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('👾', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      const Flexible(
                        child: Text(
                          'Creeper',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              children: [
                _buildTestsList(context, pendingTests, kid, true, t),
                _buildTestsList(context, completedTests, kid, false, t),
                _buildChildCreeperTab(context, kid),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildCreeperTab(BuildContext context, UserEntity kid) {
    final creeperProvider = context.watch<CreeperProvider>();
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final isSk = context.watch<LanguageProvider>().languageCode == 'sk';
    final kidColor = AppColors.getThemeColorByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;

    final familyId = kid.familyId ?? kid.parentId ?? kid.uid;
    final defaultQuest = CreeperQuestModel.buildDefaultUnit3Quest(
      familyId: familyId,
      childId: kid.uid,
    );
    final allQuests = [...creeperProvider.quests, defaultQuest];

    if (creeperProvider.isLoading) {
      return Center(child: CircularProgressIndicator(color: kidColor));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: allQuests.length,
      itemBuilder: (context, index) {
        final quest = allQuests[index];
        final isCompleted = quest.status == 'completed';

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isCompleted
                  ? const Color(0xFF10B981).withOpacity(0.5)
                  : borderColor,
              width: isCompleted ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.25 : 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text('👾', style: TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quest.title,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: textColor),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${quest.words.length} ${isSk ? 'anglických slovíčok' : 'English words'}${quest.deadline.isNotEmpty ? ' • ⏰ ${quest.deadline}' : ''}',
                          style: TextStyle(fontSize: 12, color: subTextColor),
                        ),
                      ],
                    ),
                  ),
                  if (isCompleted)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isSk ? '✅ Splnené' : '✅ Done',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '🪙 +${quest.rewardPoints} b.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '💥 -${quest.penaltyPoints} b.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.redAccent),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => CreeperGameScreen(quest: quest)),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(
                      isCompleted
                          ? (isSk ? 'TRÉNOVAŤ' : 'PRACTICE')
                          : (isSk ? 'HRAŤ 👾' : 'PLAY 👾'),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isCompleted ? kidColor : const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTestsList(BuildContext context, List<TestModel> testsList, UserEntity kid, bool isPending, String Function(String) t) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isSk = langProvider.languageCode == 'sk';
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final kidColor = AppColors.getThemeColorByIndex(
      kid.themeIndex,
      displayName: kid.displayName,
      avatarUrl: kid.avatarUrl,
    );

    if (testsList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_rounded, size: 64, color: kidColor.withOpacity(0.45)),
            const SizedBox(height: 16),
            Text(
              isPending
                  ? (isSk ? 'Nemáš žiadne čakajúce testy. Skvelá práca! 🎉' : 'No pending tests. Great job! 🎉')
                  : (isSk ? 'Ešte si nedokončil žiadny test.' : 'No completed tests yet.'),
              style: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight.withOpacity(0.8), fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 82),
      itemCount: testsList.length,
      itemBuilder: (context, index) {
        final test = testsList[index];
        final subjectColor = _getSubjectColor(test.subject);
        final subjectIcon = _getSubjectIcon(test.subject);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: subjectColor.withOpacity(isDark ? 0.2 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(subjectIcon, color: subjectColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      test.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: isDark ? Colors.white : AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: subjectColor.withOpacity(isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            test.subject,
                            style: TextStyle(color: subjectColor, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "${test.createdAt.day}.${test.createdAt.month}.${test.createdAt.year}",
                          style: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight, fontSize: 11),
                        ),
                      ],
                    ),
                    if (!isPending && test.score != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: AppColors.kidsYellow, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            isSk ? "Úspešnosť: ${test.score}%  •  +${test.pointsEarned} ⭐" : "Score: ${test.score}%  •  +${test.pointsEarned} ⭐",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () {
                  if (isPending) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => TestTakerScreen(test: test),
                      ),
                    ).then((_) {
                      Provider.of<TestProvider>(context, listen: false)
                          .loadTestsForChild(kid.familyId ?? kid.uid, kid.uid);
                    });
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => TestTakerScreen(test: test, isReviewMode: true),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPending ? kidColor : (isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade100),
                  foregroundColor: isPending ? Colors.white : (isDark ? Colors.white : AppColors.textDark),
                  elevation: isPending ? 2 : 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: Text(
                  isPending
                      ? (isSk ? 'Spustiť' : 'Start')
                      : (isSk ? 'Výsledky' : 'Review'),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getDateString(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  List<DateTime> _getCurrentWeekDays() {
    final now = DateTime.now();
    final firstDayOfWeek = now.subtract(Duration(days: now.weekday - 1));
    return List.generate(14, (i) => firstDayOfWeek.add(Duration(days: i)));
  }

  String _formatScheduleDays(List<int> days, String Function(String) t, String langCode) {
    if (days.isEmpty) return t('everyday_task');
    final shortDaysSk = {1: 'Po', 2: 'Ut', 3: 'St', 4: 'Št', 5: 'Pi', 6: 'So', 7: 'Ne'};
    final shortDaysEn = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
    final mapping = langCode == 'sk' ? shortDaysSk : shortDaysEn;
    final sortedDays = List<int>.from(days)..sort();
    return sortedDays.map((d) => mapping[d] ?? '').where((s) => s.isNotEmpty).join(', ');
  }

  Widget _buildWeekStrip(BuildContext context, DateTime selectedDate, ValueChanged<DateTime> onDateSelected, Color activeColor) {
    final days = _getCurrentWeekDays();
    final isSk = Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk';
    final shortDaysSk = {1: 'Po', 2: 'Ut', 3: 'St', 4: 'Št', 5: 'Pi', 6: 'So', 7: 'Ne'};
    final shortDaysEn = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
    final mapping = isSk ? shortDaysSk : shortDaysEn;

    return Container(
      height: 70,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: days.map((date) {
            final isSelected = DateUtils.isSameDay(date, selectedDate);
            final dayName = mapping[date.weekday] ?? '';
            final isToday = DateUtils.isSameDay(date, DateTime.now());

            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: InkWell(
                onTap: () => onDateSelected(date),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 50,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? activeColor : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? activeColor
                          : isToday
                              ? activeColor.withOpacity(0.5)
                              : Colors.grey.shade200,
                      width: isToday ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [BoxShadow(color: activeColor.withOpacity(0.25), blurRadius: 6, offset: const Offset(0, 3))]
                        : [],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayName,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey.shade600,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${date.day}",
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textDark,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class PhotoProofDialog extends StatefulWidget {
  final TaskEntity chore;
  final String Function(String) t;
  final Function(String) onSubmitted;

  const PhotoProofDialog({
    super.key,
    required this.chore,
    required this.t,
    required this.onSubmitted,
  });

  @override
  State<PhotoProofDialog> createState() => _PhotoProofDialogState();
}

class _PhotoProofDialogState extends State<PhotoProofDialog> {
  File? _imageFile;
  String? _mockImageUrl;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  String _getMockImageUrl(String title) {
    final t = title.toLowerCase();
    if (t.contains('room') || t.contains('izb')) {
      return 'https://images.unsplash.com/photo-1598928506311-c55ded91a20c?auto=format&fit=crop&q=80&w=600'; // Clean bedroom
    } else if (t.contains('dish') || t.contains('riad') || t.contains('tanier')) {
      return 'https://images.unsplash.com/photo-1581622558663-b2e33377dfb2?auto=format&fit=crop&q=80&w=600'; // Clean dishes
    } else if (t.contains('homework') || t.contains('knih') || t.contains('skol') || t.contains('read') || t.contains('cit')) {
      return 'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?auto=format&fit=crop&q=80&w=600'; // Homework/reading
    } else if (t.contains('flower') || t.contains('kvety') || t.contains('rastlin') || t.contains('water')) {
      return 'https://images.unsplash.com/photo-1416879595882-3373a0480b5b?auto=format&fit=crop&q=80&w=600'; // Flowers/plants
    } else if (t.contains('teeth') || t.contains('zub')) {
      return 'https://images.unsplash.com/photo-1559599189-fe84dea4eb79?auto=format&fit=crop&q=80&w=600'; // Toothbrushing
    }
    return 'https://images.unsplash.com/photo-1517646287270-a5a9ca602e5c?auto=format&fit=crop&q=80&w=600'; // General task complete placeholder
  }

  Future<void> _handleImageSelection(ImageSource source) async {
    if (AppConfig.useMockData) {
      setState(() {
        _mockImageUrl = _getMockImageUrl(widget.chore.title);
        _imageFile = null;
      });
      return;
    }

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 60,
      );
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          _mockImageUrl = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final hasImage = _imageFile != null || _mockImageUrl != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10.0,
              offset: Offset(0.0, 10.0),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    t('photo_dialog_title'),
                    style: const TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textLight),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              t('photo_dialog_desc'),
              style: const TextStyle(
                fontSize: 13.0,
                color: AppColors.textLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            // Image Preview Box
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              clipBehavior: Clip.antiAlias,
              child: hasImage
                  ? (_mockImageUrl != null
                      ? Image.network(
                          _mockImageUrl!,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(child: CircularProgressIndicator());
                          },
                        )
                      : Image.file(
                          _imageFile!,
                          fit: BoxFit.cover,
                        ))
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 40,
                          color: AppColors.childPrimary.withOpacity(0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t('no_photo_taken'),
                          style: TextStyle(
                            color: AppColors.textLight.withOpacity(0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 20),
            // Buttons to pick image
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleImageSelection(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded, size: 16),
                    label: Text(t('take_photo_btn'), style: const TextStyle(fontSize: 11)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade50,
                      foregroundColor: Colors.blue.shade700,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleImageSelection(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded, size: 16),
                    label: Text(t('choose_gallery_btn'), style: const TextStyle(fontSize: 11)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade50,
                      foregroundColor: Colors.orange.shade700,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                    onPressed: (!hasImage || _isUploading)
                        ? null
                        : () async {
                            setState(() {
                              _isUploading = true;
                            });
                            
                            String finalUrl;
                            if (_mockImageUrl != null) {
                              finalUrl = _mockImageUrl!;
                            } else {
                              try {
                                final bytes = await _imageFile!.readAsBytes();
                                final base64Str = base64Encode(bytes);
                                finalUrl = 'data:image/jpeg;base64,$base64Str';
                              } catch (e) {
                                finalUrl = _imageFile!.path; // Fallback
                              }
                            }
                            widget.onSubmitted(finalUrl);
                            Navigator.of(context).pop();
                          },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.childPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                ),
                child: _isUploading
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        t('i_did_it_btn'),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.child,
  });

  final double minHeight;
  final double maxHeight;
  final Widget child;

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overridesParent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        child != oldDelegate.child;
  }
}
