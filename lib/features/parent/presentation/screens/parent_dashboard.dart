import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/widgets/floating_island_nav_bar.dart';
import '../../../../core/widgets/app_logo_widget.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/family_login_screen.dart';
import '../../../auth/presentation/screens/member_profile_screen.dart';
import '../../../../core/services/widget_service.dart';
import '../../../tasks/presentation/providers/task_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/widgets/avatar_widget.dart';
import '../../../tasks/domain/entities/task_entity.dart';
import '../../../tasks/data/datasources/database_service.dart';
import '../../../../core/utils/task_icon_helper.dart';
import '../../../../core/utils/reward_icon_helper.dart';
import 'create_task_screen.dart';
import 'manage_kids_screen.dart';
import '../../../rewards/presentation/providers/rewards_provider.dart';
import '../../../rewards/domain/entities/reward_entity.dart';
import '../../../rewards/presentation/widgets/rewards_section_widget.dart';
import '../../../tasks/presentation/widgets/tasks_section_widget.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/app_launcher.dart';
import '../../../book_diary/presentation/providers/book_diary_provider.dart';
import '../../../book_diary/domain/entities/book_entity.dart';
import '../../../book_diary/presentation/screens/book_detail_screen.dart';
import '../../../../core/utils/print_helper.dart';
import '../../../testing/presentation/screens/parent_testing_hub.dart';
import '../../../exercise/presentation/providers/exercise_provider.dart';
import '../../../exercise/presentation/screens/add_exercise_screen.dart';
import '../../../exercise/domain/entities/exercise_entity.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../ai_agent/presentation/widgets/ai_assistant_sheet.dart';

class ParentDashboard extends StatefulWidget {
  const ParentDashboard({super.key});

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentIndex = 0;
  String? _selectedChildId;
  DateTime _selectedDate = DateTime.now();
  String? _selectedChildFilterId;
  String _timeFilterMode = 'day';

  StreamSubscription<String>? _notificationSubscription;
  bool _hasShownDutiesReminder = false;
  String? _lastWidgetSyncSignature;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    
    // Subscribe to tasks and rewards
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final parent = Provider.of<AuthProvider>(context, listen: false).currentUser;
      if (parent != null) {
        final familyId = parent.familyId ?? parent.uid;
        Provider.of<TaskProvider>(context, listen: false).subscribeToTasksForParent(familyId);
        
        final rewardsProvider = Provider.of<RewardsProvider>(context, listen: false);
        rewardsProvider.subscribeToRewards(familyId);
        rewardsProvider.subscribeToRequestsForParent(familyId);

        Provider.of<BookDiaryProvider>(context, listen: false).subscribeToBooksForFamily(familyId);
        Provider.of<ExerciseProvider>(context, listen: false).subscribeToExercises(familyId);

        final notificationService = Provider.of<NotificationService>(context, listen: false);
        notificationService.startListeningToFirestoreNotifications(parent.uid);
        notificationService.subscribeToUserTopic(parent.uid);

        _notificationSubscription = notificationService.notificationStream.listen((msg) {
          if (mounted) {
            _showNotificationDialog(msg);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notificationSubscription?.cancel();
    try {
      Provider.of<NotificationService>(context, listen: false).stopListeningToFirestoreNotifications();
    } catch (_) {}
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final rewardsProvider = context.watch<RewardsProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final t = langProvider.translate;
    final parent = authProvider.currentUser;
    final todayStr = DatabaseService.getTodayDateString();
    final selectedDateStr = _getDateString(_selectedDate);

    final tasks = taskProvider.tasks;
    if (!_hasShownDutiesReminder && tasks.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_hasShownDutiesReminder) {
          _checkPendingDutiesReminder(tasks);
        }
      });
    }

    if (parent != null && !taskProvider.isLoading) {
      final familyId = parent.familyId ?? parent.uid;
      final dayMode = authProvider.dayMode;
      final children = authProvider.children;
      final syncSig =
          "$familyId|$dayMode|${children.map((c) => '${c.uid}:${c.themeIndex}:${c.displayName}').join(',')}|${tasks.map((t) => '${t.id}:${t.getStatusForDate(todayStr).name}:${t.title}:${t.points}').join(',')}";
      if (_lastWidgetSyncSignature != syncSig) {
        _lastWidgetSyncSignature = syncSig;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            WidgetService.updateWidgetTasks(tasks, children, dayMode, familyId);
          }
        });
      }
    }

    if (parent == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDesktop = MediaQuery.of(context).size.width >= 800;

    Widget mainBody = _currentIndex == 0
        ? const TasksSectionWidget(isParentView: true)
        : (_currentIndex == 1
            ? ParentTestingHub(
                parentId: parent.uid,
                familyId: parent.familyId ?? parent.uid,
              )
            : (_currentIndex == 2
                ? _buildRewardsSection(context, rewardsProvider, authProvider, t)
                : (_currentIndex == 3
                    ? _buildParentBookDiarySection(context, authProvider, t)
                    : _buildParentExerciseSection(context, authProvider, t))));

    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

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
                  MaterialPageRoute(builder: (_) => MemberProfileScreen(member: parent)),
                );
              },
              child: AvatarWidget(
                avatarUrl: parent.avatarUrl,
                radius: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    authProvider.familyName != null ? "Rodina ${authProvider.familyName}" : t('parent_dashboard_title'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    "${t('welcome_msg')}${parent.displayName}${authProvider.familyCode != null ? '  •  Kód: ${authProvider.familyCode}' : ''}",
                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const AppLogoWidget(size: 30),
          ],
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: AppColors.getThemeGradientByIndex(
              parent.themeIndex,
              displayName: parent.displayName,
              avatarUrl: parent.avatarUrl,
            ),
          ),
        ),
        actions: [
          _buildThemeToggle(context),
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MemberProfileScreen(member: parent)),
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
            tooltip: t('logout_tooltip'),
          ),
        ],
      ),
      body: isDesktop
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
                  selectedIconTheme: IconThemeData(
                    color: AppColors.getThemeColorByIndex(
                      parent.themeIndex,
                      displayName: parent.displayName,
                      avatarUrl: parent.avatarUrl,
                    ),
                    size: 28,
                  ),
                  selectedLabelTextStyle: TextStyle(
                    color: AppColors.getThemeColorByIndex(
                      parent.themeIndex,
                      displayName: parent.displayName,
                      avatarUrl: parent.avatarUrl,
                    ),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  unselectedIconTheme: IconThemeData(color: isDark ? Colors.white60 : AppColors.textLight),
                  unselectedLabelTextStyle: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight, fontSize: 11),
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(Icons.playlist_add_check_rounded),
                      label: Text(t('family_chores')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.school_rounded),
                      label: Text(langProvider.languageCode == 'sk' ? 'Testy' : 'Tests'),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.card_giftcard_rounded),
                      label: Text(t('tab_rewards')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.menu_book_rounded),
                      label: Text(t('book_diary_title')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.fitness_center_rounded),
                      label: Text(langProvider.languageCode == 'sk' ? 'Rozcvička' : 'Workout'),
                    ),
                  ],
                ),
                VerticalDivider(thickness: 1, width: 1, color: isDark ? Colors.white12 : const Color(0xFFE5E7EB)),
                Expanded(
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: mainBody,
                    ),
                  ),
                ),
              ],
            )
          : mainBody,
      floatingActionButton: (_currentIndex == 3 || _currentIndex == 4)
          ? Padding(
              padding: EdgeInsets.only(
                bottom: isDesktop ? 8 : MediaQuery.of(context).padding.bottom + 12,
              ),
              child: _currentIndex == 3
                  ? FloatingActionButton.extended(
                      onPressed: () {
                        final children = authProvider.children;
                        final selected = children.isNotEmpty
                            ? children.firstWhere(
                                (c) => c.uid == _selectedChildId,
                                orElse: () => children.first,
                              )
                            : null;
                        _showParentAddBookDialog(context, authProvider, selected, t);
                      },
                      backgroundColor: AppColors.getThemeColorByIndex(
                        parent.themeIndex,
                        displayName: parent.displayName,
                        avatarUrl: parent.avatarUrl,
                      ),
                      icon: const Icon(Icons.menu_book_rounded, color: Colors.white),
                      label: Text(
                        langProvider.languageCode == 'sk' ? 'Pridať knižku' : 'Add Book',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    )
                  : FloatingActionButton.extended(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddExerciseScreen(
                              familyId: parent.familyId ?? parent.uid,
                            ),
                          ),
                        );
                      },
                      backgroundColor: AppColors.getThemeColorByIndex(
                        parent.themeIndex,
                        displayName: parent.displayName,
                        avatarUrl: parent.avatarUrl,
                      ),
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: Text(
                        langProvider.languageCode == 'sk' ? 'Pridať cvičenie' : 'Add Exercise',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
            )
          : null,
      bottomNavigationBar: isDesktop
          ? null
          : FloatingIslandNavBar(
              currentIndex: _currentIndex,
              isDark: isDark,
              activePillGradient: AppColors.getThemeGradientByIndex(
                parent.themeIndex,
                displayName: parent.displayName,
                avatarUrl: parent.avatarUrl,
              ),
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              items: [
                FloatingNavItem(
                  icon: Icons.playlist_add_check_rounded,
                  label: t('family_chores'),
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

  Widget _buildParentChildStreakBadge(UserEntity child) {
    String emoji = "🔥";
    switch (child.activeStreakTheme) {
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withOpacity(0.2), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 2),
          Text(
            "${child.streakCount}",
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 10,
              color: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickPointsDialog(BuildContext context, UserEntity child, bool isAdding) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final notificationService = Provider.of<NotificationService>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final t = langProvider.translate;

    final pointsController = TextEditingController();
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
          ),
          scrollable: true,
          title: Row(
            children: [
              Icon(
                isAdding ? Icons.add_circle : Icons.remove_circle,
                color: isAdding ? Colors.blue : Colors.red,
              ),
              const SizedBox(width: 8),
              Text(
                t('quick_points_title'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: pointsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: t('reward_cost_label'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return langProvider.languageCode == 'sk' ? 'Zadajte počet bodov' : 'Enter points';
                    }
                    final p = int.tryParse(val);
                    if (p == null || p <= 0) {
                      return langProvider.languageCode == 'sk' ? 'Zadajte kladné číslo' : 'Enter a positive number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: t('quick_points_reason'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return langProvider.languageCode == 'sk' ? 'Zadajte dôvod' : 'Enter a reason';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                langProvider.languageCode == 'sk' ? 'Zrušiť' : 'Cancel',
                style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final pts = int.parse(pointsController.text);
                  final finalPoints = isAdding ? pts : -pts;
                  final reason = reasonController.text;

                  Navigator.of(dialogContext).pop();

                  await authProvider.adjustChildPoints(
                    child.uid,
                    finalPoints,
                    reason,
                    notificationService: notificationService,
                  );

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(t('quick_points_added')),
                        backgroundColor: isAdding ? Colors.blue : Colors.redAccent,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isAdding ? Colors.blue : Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t('save_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showCreateRewardDialog(BuildContext context, RewardsProvider rewardsProvider, String parentId, {RewardEntity? rewardToEdit}) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final t = langProvider.translate;

    final titleController = TextEditingController(text: rewardToEdit?.title);
    final descController = TextEditingController(text: rewardToEdit?.description);
    final pointsController = TextEditingController(text: rewardToEdit?.pointsRequired.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    bool isShared = rewardToEdit?.isShared ?? false;
    String selectedIconKey = rewardToEdit?.iconKey ?? RewardIconHelper.inferIconKey(rewardToEdit?.iconKey, rewardToEdit?.title);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
              ),
              title: Text(
                rewardToEdit != null ? t('edit_reward_title') : t('create_reward_title'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: RewardIconHelper.availableIcons.any((i) => i.key == selectedIconKey) ? selectedIconKey : 'default',
                        decoration: InputDecoration(
                          labelText: langProvider.languageCode == 'sk' ? 'Ikona odmeny' : 'Reward Icon',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(6.0),
                            child: RewardIconHelper.buildModernRewardIconBadge(selectedIconKey, title: titleController.text, size: 28, iconSize: 14),
                          ),
                        ),
                        items: RewardIconHelper.availableIcons.map((item) {
                          return DropdownMenuItem<String>(
                            value: item.key,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(item.iconData, color: item.color, size: 18),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    langProvider.languageCode == 'sk' ? item.labelSk : item.labelEn,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              selectedIconKey = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: t('reward_title_label'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onChanged: (val) {
                          if (rewardToEdit == null && (selectedIconKey == 'default' || selectedIconKey.isEmpty)) {
                            final inferred = RewardIconHelper.inferIconKey(null, val);
                            if (inferred != 'default') {
                              setState(() {
                                selectedIconKey = inferred;
                              });
                            }
                          }
                        },
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return langProvider.languageCode == 'sk' ? 'Zadajte názov odmeny' : 'Enter reward title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: descController,
                        decoration: InputDecoration(
                          labelText: t('reward_desc_label'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: pointsController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: t('reward_cost_label'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return langProvider.languageCode == 'sk' ? 'Zadajte body' : 'Enter points';
                          }
                          final p = int.tryParse(val);
                          if (p == null || p <= 0) {
                            return langProvider.languageCode == 'sk' ? 'Zadajte kladné číslo' : 'Enter a positive number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: Text(
                          t('is_shared_label'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        value: isShared,
                        onChanged: (val) {
                          setState(() {
                            isShared = val;
                          });
                        },
                        activeColor: AppColors.parentPrimary,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    langProvider.languageCode == 'sk' ? 'Zrušiť' : 'Cancel',
                    style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final title = titleController.text;
                      final desc = descController.text;
                      final pts = int.parse(pointsController.text);

                      Navigator.of(dialogContext).pop();

                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      final familyId = authProvider.currentUser?.familyId ?? parentId;

                      if (rewardToEdit != null) {
                        await rewardsProvider.updateReward(
                          rewardToEdit.id,
                          title,
                          desc,
                          pts,
                          parentId,
                          isShared: isShared,
                          familyId: familyId,
                          contributions: rewardToEdit.contributions,
                          iconKey: selectedIconKey,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(t('reward_updated_success')),
                              backgroundColor: AppColors.parentPrimary,
                            ),
                          );
                        }
                      } else {
                        await rewardsProvider.createReward(title, desc, pts, parentId, isShared: isShared, familyId: familyId, iconKey: selectedIconKey);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(t('reward_created_success')),
                              backgroundColor: AppColors.parentPrimary,
                            ),
                          );
                        }
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.parentPrimary,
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

  void _showRejectRequestDialog(BuildContext context, RewardsProvider rewardsProvider, String requestId) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final t = langProvider.translate;

    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
          ),
          title: Text(
            t('reject_reason_label'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: reasonController,
              decoration: InputDecoration(
                hintText: t('reject_reason_hint'),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return langProvider.languageCode == 'sk' ? 'Zadajte dôvod' : 'Enter reason';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                langProvider.languageCode == 'sk' ? 'Zrušiť' : 'Cancel',
                style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final reason = reasonController.text;

                  Navigator.of(dialogContext).pop();

                  await rewardsProvider.rejectRewardRequest(requestId, reason);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(langProvider.languageCode == 'sk' ? 'Žiadosť zamietnutá' : 'Request rejected'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t('reject_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRewardsSection(BuildContext context, RewardsProvider rewardsProvider, AuthProvider authProvider, String Function(String) t) {
    final parent = authProvider.currentUser;
    if (parent == null) return const SizedBox();
    return RewardsSectionWidget(
      currentUser: parent,
      isParent: true,
      showTopGreetingBar: false,
      showParentPointsAdminBar: true,
    );
  }

  Widget _buildRequestsList(BuildContext context, RewardsProvider rewardsProvider, AuthProvider authProvider, String Function(String) t) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final reqs = rewardsProvider.requests;
    if (reqs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.card_giftcard_rounded, size: 48, color: AppColors.textLight.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              langProvider.languageCode == 'sk' ? 'Žiadne žiadosti o odmenu' : 'No reward requests',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: reqs.length,
      itemBuilder: (context, index) {
        final req = reqs[index];
        final child = authProvider.children.firstWhere(
          (c) => c.uid == req.childId,
          orElse: () => UserEntity(uid: req.childId, email: '', displayName: req.childName, role: 'child'),
        );

        final lowercaseTitle = req.rewardTitle.toLowerCase();
        final isScreenTime = lowercaseTitle.contains('screen time') ||
            lowercaseTitle.contains('obrazovk') ||
            lowercaseTitle.contains('tablet') ||
            lowercaseTitle.contains('mobil');

        Color statusColor;
        String statusText;
        switch (req.status) {
          case 'pending':
            statusColor = AppColors.pending;
            statusText = t('status_pending');
            break;
          case 'approved':
            statusColor = AppColors.approved;
            statusText = t('status_approved');
            break;
          case 'rejected':
            statusColor = Colors.red;
            statusText = langProvider.languageCode == 'sk' ? 'Zamietnuté' : 'Rejected';
            break;
          default:
            statusColor = Colors.grey;
            statusText = req.status;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.01),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              AvatarWidget(
                avatarUrl: child.avatarUrl,
                radius: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          child.displayName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      req.rewardTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark),
                    ),
                    if (req.status == 'rejected' && req.rejectionReason != null && req.rejectionReason!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        "${t('reject_reason_label')}: ${req.rejectionReason}",
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      "${req.requestedAt.day}.${req.requestedAt.month}.${req.requestedAt.year}",
                      style: const TextStyle(color: AppColors.textLight, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "${req.points} ${t('points_short')}",
                      style: TextStyle(color: Colors.amber.shade900, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                  if (req.status == 'pending') ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (isScreenTime) ...[
                          ElevatedButton.icon(
                            onPressed: () => AppLauncher.launchFamilyLink(),
                            icon: const Icon(Icons.open_in_new, size: 14, color: Colors.white),
                            label: Text(
                              t('family_link_btn'),
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade600,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        IconButton(
                          icon: const Icon(Icons.check_circle, color: AppColors.approved, size: 28),
                          onPressed: () {
                            rewardsProvider.approveRewardRequest(req.id, req.childId, req.points).then((_) {
                              authProvider.loadChildren();
                            });
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: t('approve_btn'),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.cancel, color: Colors.red, size: 28),
                          onPressed: () => _showRejectRequestDialog(context, rewardsProvider, req.id),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: t('reject_btn'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRewardsList(BuildContext context, RewardsProvider rewardsProvider, String parentId, String Function(String) t) {
    final rewards = rewardsProvider.rewards;
    if (rewards.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.card_giftcard_rounded, size: 48, color: AppColors.textLight.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk' 
                  ? 'Žiadne vytvorené odmeny' 
                  : 'No rewards created',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: rewards.length,
      itemBuilder: (context, index) {
        final reward = rewards[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.01),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              RewardIconHelper.buildModernRewardIconBadge(reward.iconKey, title: reward.title, size: 42, iconSize: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reward.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark),
                    ),
                    if (reward.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        reward.description,
                        style: const TextStyle(color: AppColors.textLight, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                    onPressed: () => _showCreateRewardDialog(context, rewardsProvider, parentId, rewardToEdit: reward),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                    tooltip: "Upraviť odmenu",
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                    onPressed: () => _confirmDeleteReward(context, reward, t),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                    tooltip: "Vymazať odmenu",
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.amber.shade200, width: 0.5),
                    ),
                    child: Text(
                      "${reward.pointsRequired} ${t('points_short')}",
                      style: TextStyle(color: Colors.amber.shade800, fontWeight: FontWeight.bold, fontSize: 13),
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

  Widget _buildChildrenSection(BuildContext context, AuthProvider authProvider, String Function(String) t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t('my_kids'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ManageKidsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.manage_accounts, size: 18),
                label: Text(t('manage_kids_btn')),
                style: TextButton.styleFrom(foregroundColor: AppColors.parentPrimary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          authProvider.children.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Column(
                      children: [
                        Text(
                          t('no_kids_msg'),
                          style: TextStyle(color: AppColors.textLight.withOpacity(0.8)),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ManageKidsScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.parentPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(t('register_child_btn')),
                        ),
                      ],
                    ),
                  ),
                )
              : SizedBox(
                  height: 98,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: authProvider.children.length,
                    itemBuilder: (context, index) {
                      final child = authProvider.children[index];
                      return Container(
                        margin: const EdgeInsets.only(right: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                             AvatarWidget(
                               avatarUrl: child.avatarUrl,
                               radius: 24,
                             ),
                            const SizedBox(width: 12),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      child.displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    if (child.streakCount > 0) ...[
                                      const SizedBox(width: 6),
                                      _buildParentChildStreakBadge(child),
                                    ],
                                  ],
                                ),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.childPrimary.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        "${child.points} Pts",
                                        style: const TextStyle(
                                          color: AppColors.childPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle, color: Colors.blue, size: 22),
                                      onPressed: () => _showQuickPointsDialog(context, child, true),
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                      tooltip: "+ Body",
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle, color: Colors.red, size: 22),
                                      onPressed: () => _showQuickPointsDialog(context, child, false),
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                      tooltip: "- Body",
                                    ),
                                  ],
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
      ),
    );
  }

  void _showFamilyModeBottomSheet(BuildContext context, AuthProvider auth, String Function(String) t) {
    final currentMode = auth.rawDayMode;
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final isSk = langProvider.languageCode == 'sk';

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 20, 16, MediaQuery.of(context).padding.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isSk ? "Vybrať režim dňa rodiny" : "Select Family Day Mode",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: isDark ? Colors.white : AppColors.textDark,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                _buildModeOption(
                  context: context,
                  auth: auth,
                  mode: 'auto',
                  title: isSk ? "Automatický režim 📅" : "Automatic Mode 📅",
                  subtitle: isSk 
                      ? "Cez týždeň škola, cez víkend voľno. Režim sa určí sám." 
                      : "School during weekdays, vacation during weekends.",
                  color: Colors.purple,
                  icon: Icons.calendar_today_rounded,
                  isSelected: currentMode == 'auto',
                ),
                _buildModeOption(
                  context: context,
                  auth: auth,
                  mode: 'school',
                  title: isSk ? "Školský režim 🏫" : "School Mode 🏫",
                  subtitle: isSk 
                      ? "Vždy zapnuté školské a každodenné úlohy." 
                      : "Always show school and everyday chores.",
                  color: Colors.blue,
                  icon: Icons.school_rounded,
                  isSelected: currentMode == 'school',
                ),
                _buildModeOption(
                  context: context,
                  auth: auth,
                  mode: 'vacation',
                  title: isSk ? "Prázdninový / Víkendový ☀️" : "Vacation / Weekend ☀️",
                  subtitle: isSk 
                      ? "Vždy zapnuté prázdninové/víkendové a každodenné úlohy." 
                      : "Always show vacation/weekend and everyday chores.",
                  color: Colors.orange,
                  icon: Icons.beach_access_rounded,
                  isSelected: currentMode == 'vacation',
                ),
                _buildModeOption(
                  context: context,
                  auth: auth,
                  mode: 'sick',
                  title: isSk ? "Choroba / Lekár 🤒" : "Sick / Doctor Day 🤒",
                  subtitle: isSk 
                      ? "Režim voľna. Zobrazujú sa iba jednorazové úlohy." 
                      : "Day off. Only shows one-time chores.",
                  color: Colors.teal,
                  icon: Icons.sick_rounded,
                  isSelected: currentMode == 'sick',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeOption({
    required BuildContext context,
    required AuthProvider auth,
    required String mode,
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        auth.updateFamilyDayMode(mode);
        Navigator.of(context).pop();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.08) : Colors.transparent,
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppColors.textLight),
                  ),
                ],
               ),
             ),
             if (isSelected)
               Icon(Icons.check_circle_rounded, color: color, size: 20),
           ],
         ),
       ),
     );
   }

  Widget _buildFamilyModeCard(BuildContext context, AuthProvider auth, String Function(String) t) {
    final mode = auth.rawDayMode;
    final resolvedMode = auth.dayMode;
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isSk = langProvider.languageCode == 'sk';

    Color startColor;
    Color endColor;
    IconData icon;
    String title;
    String activeStatusText;

    if (mode == 'auto') {
      startColor = Colors.purple.shade400;
      endColor = Colors.deepPurple.shade600;
      icon = Icons.calendar_today_rounded;
      title = isSk ? "Automatický režim" : "Automatic Mode";
      activeStatusText = resolvedMode == 'school' 
          ? (isSk ? "Dnes: Školský režim 🏫" : "Today: School Mode 🏫")
          : (isSk ? "Dnes: Víkend / Voľno ☀️" : "Today: Weekend / Off ☀️");
    } else if (mode == 'school') {
      startColor = Colors.blue.shade500;
      endColor = Colors.indigo.shade600;
      icon = Icons.school_rounded;
      title = isSk ? "Školský režim" : "School Mode";
      activeStatusText = isSk ? "Vždy zapnuté školské povinnosti" : "Always school chores";
    } else if (mode == 'vacation') {
      startColor = Colors.orange.shade400;
      endColor = Colors.deepOrange.shade600;
      icon = Icons.beach_access_rounded;
      title = isSk ? "Prázdniny / Víkend" : "Vacation / Weekend";
      activeStatusText = isSk ? "Vždy zapnuté prázdninové voľno" : "Always vacation chores";
    } else { // sick
      startColor = Colors.teal.shade400;
      endColor = Colors.teal.shade700;
      icon = Icons.sick_rounded;
      title = isSk ? "Choroba / Lekár" : "Sick / Doctor Day";
      activeStatusText = isSk ? "Všetky povinnosti pozastavené 🤒" : "Chores suspended 🤒";
    }

    return InkWell(
      onTap: () => _showFamilyModeBottomSheet(context, auth, t),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [startColor, endColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: endColor.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSk ? "AKTUÁLNY REŽIM DŇA (ŤAPNI PRE ZMENU)" : "CURRENT DAY MODE (TAP TO CHANGE)",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activeStatusText,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildWidgetSettingsCard(BuildContext context, String Function(String) t) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isSk = langProvider.languageCode == 'sk';
    
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final prefs = snapshot.data!;
        final bgType = prefs.getString('widget_background_type') ?? 'transparent';
        
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.widgets_rounded, color: Colors.purple.shade600),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSk ? "Vzhľad widgetu na ploche" : "Widget Background Style",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14),
                    ),
                    Text(
                      isSk ? "Zvoľ si priehľadné alebo biele pozadie" : "Toggle between transparent and white style",
                      style: const TextStyle(color: AppColors.textLight, fontSize: 11),
                    ),
                  ],
                ),
              ),
              DropdownButton<String>(
                value: bgType,
                underline: const SizedBox(),
                borderRadius: BorderRadius.circular(12),
                icon: const Icon(Icons.arrow_drop_down, color: AppColors.textDark),
                items: [
                  DropdownMenuItem(
                    value: 'transparent',
                    child: Text(isSk ? "Priesvitné" : "Transparent", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  DropdownMenuItem(
                    value: 'white',
                    child: Text(isSk ? "Biele" : "White", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ],
                onChanged: (val) async {
                  if (val != null) {
                    await prefs.setString('widget_background_type', val);
                    final authProvider = Provider.of<AuthProvider>(context, listen: false);
                    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
                    final familyId = authProvider.currentUser?.familyId;
                    if (familyId != null) {
                      await WidgetService.updateWidgetTasks(
                        taskProvider.tasks,
                        authProvider.familyMembers,
                        authProvider.dayMode,
                        familyId,
                      );
                    }
                    setState(() {});
                  }
                },
              ),
            ],
          ),
        );
      }
    );
  }

  void _confirmDeleteReward(BuildContext context, RewardEntity reward, String Function(String) t) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final isSk = t('approve_btn') == 'Schváliť' || true;
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isSk ? "Vymazať odmenu?" : "Delete reward?"),
          content: Text(
            isSk 
                ? "Naozaj chcete natrvalo vymazať odmenu \"${reward.title}\"?"
                : "Are you sure you want to permanently delete reward \"${reward.title}\"?"
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(isSk ? "Zrušiť" : "Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Provider.of<RewardsProvider>(context, listen: false)
                    .deleteReward(reward.id)
                    .then((_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isSk ? "Odmena bola vymazaná" : "Reward deleted"),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    });
              },
              child: Text(
                isSk ? "Vymazať" : "Delete",
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeleteTask(BuildContext context, TaskEntity task, String Function(String) t) {
    final isSk = t('approve_btn') == 'Schváliť' || true;
    final dateStr = _getDateString(_selectedDate);

    if (task.scheduleType == 'oneTime') {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(isSk ? "Vymazať úlohu?" : "Delete task?"),
            content: Text(
              isSk 
                  ? "Naozaj chcete natrvalo vymazať úlohu \"${task.title}\"?"
                  : "Are you sure you want to permanently delete task \"${task.title}\"?"
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(isSk ? "Zrušiť" : "Cancel"),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Provider.of<TaskProvider>(context, listen: false)
                      .deleteTask(task.id)
                      .then((_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isSk ? "Úloha bola vymazaná" : "Task deleted"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      });
                },
                child: Text(
                  isSk ? "Vymazať" : "Delete",
                  style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );
    } else {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(isSk ? "Vymazať opakovanú úlohu?" : "Delete recurring task?"),
            content: Text(
              isSk
                  ? "Naozaj chcete vymazať opakovanú úlohu \"${task.title}\"?\nMôžete ju zrušiť iba na dnešný deň, alebo ju vymazať úplne (pre všetky dni)."
                  : "Are you sure you want to delete the recurring task \"${task.title}\"?\nYou can cancel it for today only, or permanently delete the entire task (for all days)."
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(isSk ? "Zrušiť" : "Cancel"),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Provider.of<TaskProvider>(context, listen: false)
                      .excludeTaskDate(task.id, dateStr)
                      .then((_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isSk ? "Úloha bola na dnes zrušená" : "Task cancelled for today"),
                            backgroundColor: Colors.orangeAccent,
                          ),
                        );
                      });
                },
                child: Text(
                  isSk ? "Iba dnešný deň" : "Only today",
                  style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Provider.of<TaskProvider>(context, listen: false)
                      .deleteTask(task.id)
                      .then((_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isSk ? "Úloha bola kompletne vymazaná" : "Task completely deleted"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      });
                },
                child: Text(
                  isSk ? "Celú úlohu (všetky dni)" : "Entire task (all days)",
                  style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );
    }
  }

  Widget _buildTaskList(BuildContext context, List<TaskEntity> tasksList, AuthProvider authProvider, String selectedDateStr, String Function(String) t) {
    if (tasksList.isEmpty) {
      return SingleChildScrollView(
        child: Column(
          children: [
            Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.checklist_rounded, size: 48, color: AppColors.textLight.withOpacity(0.5)),
                  const SizedBox(height: 12),
                  Text(
                    t('no_tasks_msg'),
                    style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_timeFilterMode != 'day') {
      return _buildGroupedTaskList(context, tasksList, authProvider, t);
    }

    final sortedTasks = List<TaskEntity>.from(tasksList);
    sortedTasks.sort((a, b) {
      final timeOrder = {'morning': 0, 'noon': 1, 'afternoon': 2, 'any': 3};
      final timeA = timeOrder[a.timeOfDay] ?? 3;
      final timeB = timeOrder[b.timeOfDay] ?? 3;
      if (timeA != timeB) {
        return timeA.compareTo(timeB);
      }
      final priorityOrder = {'high': 0, 'medium': 1, 'low': 2};
      final prioA = priorityOrder[a.priority] ?? 1;
      final prioB = priorityOrder[b.priority] ?? 1;
      return prioA.compareTo(prioB);
    });

    final isDesktop = MediaQuery.of(context).size.width >= 800;
    if (isDesktop && sortedTasks.isNotEmpty) {
      final leftColumnTasks = <TaskEntity>[];
      final rightColumnTasks = <TaskEntity>[];
      for (int i = 0; i < sortedTasks.length; i++) {
        if (i % 2 == 0) {
          leftColumnTasks.add(sortedTasks[i]);
        } else {
          rightColumnTasks.add(sortedTasks[i]);
        }
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: leftColumnTasks
                        .map((task) => _buildTaskCard(context, task, authProvider, selectedDateStr, t))
                        .toList(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: rightColumnTasks
                        .map((task) => _buildTaskCard(context, task, authProvider, selectedDateStr, t))
                        .toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: sortedTasks.length,
      itemBuilder: (context, index) {
        final task = sortedTasks[index];
        return _buildTaskCard(context, task, authProvider, selectedDateStr, t);
      },
    );
  }

  Widget _buildTaskCard(BuildContext context, TaskEntity task, AuthProvider authProvider, String selectedDateStr, String Function(String) t) {
    final childName = task.assignedTo == 'all'
        ? (Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk' ? "Všetky deti" : "All kids")
        : authProvider.children
            .firstWhere((c) => c.uid == task.assignedTo,
                orElse: () => UserEntity(uid: task.assignedTo, email: '', displayName: 'Unknown Kid', role: 'child'))
            .displayName;

    final statusForToday = task.getStatusForDate(selectedDateStr);

        Color statusColor;
        String statusText;
        switch (statusForToday) {
          case TaskStatus.pending:
            statusColor = AppColors.pending;
            statusText = t('status_pending');
            break;
          case TaskStatus.completed:
            statusColor = AppColors.completed;
            statusText = t('status_review');
            break;
          case TaskStatus.approved:
            statusColor = AppColors.approved;
            statusText = t('status_approved');
            break;
          case TaskStatus.rejected:
            statusColor = Colors.redAccent;
            statusText = "Zamietnutá ❌";
            break;
        }

        final urgencyColor = task.priority == 'high'
            ? const Color(0xFFFFF1F1)
            : task.priority == 'medium'
                ? const Color(0xFFFFFBEB)
                : const Color(0xFFF0FDF4);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: urgencyColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(
              color: statusForToday == TaskStatus.completed
                  ? AppColors.completed
                  : task.priority == 'high'
                      ? Colors.red.shade200
                      : task.priority == 'medium'
                          ? Colors.orange.shade200
                          : Colors.green.shade200,
              width: statusForToday == TaskStatus.completed ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              // Left: Status Dot & Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        // Priority Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: task.priority == 'high'
                                ? Colors.red.shade100
                                : task.priority == 'medium'
                                    ? Colors.orange.shade100
                                    : Colors.green.shade100,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: task.priority == 'high'
                                  ? Colors.red.shade300
                                  : task.priority == 'medium'
                                      ? Colors.orange.shade300
                                      : Colors.green.shade300,
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            task.priority == 'high'
                                ? t('priority_high')
                                : task.priority == 'medium'
                                    ? t('priority_medium')
                                    : t('priority_low'),
                            style: TextStyle(
                              color: task.priority == 'high'
                                  ? Colors.red.shade800
                                  : task.priority == 'medium'
                                      ? Colors.orange.shade800
                                      : Colors.green.shade800,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        // Time of Day Badge
                        if (task.timeOfDay != 'any')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.blue.shade200, width: 0.5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.access_time_filled_rounded, color: Colors.blue.shade700, size: 10),
                                const SizedBox(width: 2),
                                Text(
                                  task.timeOfDay == 'morning'
                                      ? t('time_morning')
                                      : task.timeOfDay == 'noon'
                                          ? t('time_noon')
                                          : t('time_afternoon'),
                                  style: TextStyle(
                                    color: Colors.blue.shade800,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (task.scheduleType != 'oneTime')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.blue.shade100, width: 0.5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  task.scheduleType == 'schoolDay'
                                      ? Icons.school_rounded
                                      : task.scheduleType == 'vacation'
                                          ? Icons.sunny
                                          : Icons.repeat,
                                  size: 10,
                                  color: Colors.blue.shade700,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  task.scheduleType == 'schoolDay'
                                      ? t('school_day_task')
                                      : task.scheduleType == 'vacation'
                                          ? t('vacation_task')
                                          : task.scheduleType == 'specificDays'
                                              ? _formatScheduleDays(task.scheduleDays, t, Provider.of<LanguageProvider>(context, listen: false).languageCode)
                                              : t('everyday_task'),
                                  style: TextStyle(
                                    color: Colors.blue.shade700,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (task.requiresPhotoProof)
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
                                const SizedBox(width: 3),
                                Text(
                                  t('requires_photo_label'),
                                  style: TextStyle(
                                    color: Colors.purple.shade700,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Text(
                          task.assignedTo == 'all'
                              ? (Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk' ? "Priradené: Všetky deti" : "Assigned: All kids")
                              : "${t('assigned_to')}$childName",
                          style: const TextStyle(
                            color: AppColors.textLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TaskIconHelper.buildModernIconBadge(task.iconKey, title: task.title, size: 36, iconSize: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            task.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textLight,
                        ),
                      ),
                    ],
                    if (task.getProofImageUrlForDate(selectedDateStr) != null) ...[
                      const SizedBox(height: 8),
                      _buildImageThumbnail(context, task.getProofImageUrlForDate(selectedDateStr)!, t),
                    ],
                  ],
                ),
              ),

              // Right: Points & Actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CreateTaskScreen(taskToEdit: task),
                            ),
                          );
                        },
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        tooltip: "Upraviť úlohu",
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                        onPressed: () => _confirmDeleteTask(context, task, t),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        tooltip: "Vymazať úlohu",
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.childPrimary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          "+${task.points}",
                          style: const TextStyle(
                            color: AppColors.childPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (statusForToday == TaskStatus.completed || (statusForToday == TaskStatus.pending && task.isMandatory))
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            final taskProv = Provider.of<TaskProvider>(context, listen: false);
                            if (task.isMandatory) {
                              taskProv.penalizePriorityTask(
                                taskId: task.id,
                                childId: task.assignedTo,
                                pointsToDeduct: task.points,
                                dateStr: selectedDateStr,
                              ).then((_) {
                                authProvider.loadChildren();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("Odrátaných ${task.points} bodov za prioritnú úlohu a odoslané upozornenie! ⚠️"),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              });
                            } else {
                              taskProv.rejectTask(task.id, dateStr: selectedDateStr);
                            }
                          },
                          icon: const Icon(Icons.close, size: 14, color: Colors.redAccent),
                          label: Text(
                            task.isMandatory ? "Zamietnuť (-${task.points} b) ❌" : "Zamietnuť ❌",
                            style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        if (statusForToday == TaskStatus.completed)
                          ElevatedButton.icon(
                            onPressed: () {
                              Provider.of<TaskProvider>(context, listen: false)
                                  .approveTask(task.id, task.assignedTo, task.points, dateStr: selectedDateStr)
                                  .then((_) {
                                    authProvider.loadChildren();
                                  });
                            },
                            icon: const Icon(Icons.check, size: 14, color: Colors.white),
                            label: Text(t('approve_btn'), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.approved,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        );
      }

  Widget _buildImageThumbnail(BuildContext context, String imageUrl, String Function(String) t) {
    return GestureDetector(
      onTap: () => _showFullscreenProof(context, imageUrl, t),
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        height: 60,
        width: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _renderImage(imageUrl),
            Container(
              color: Colors.black.withOpacity(0.2),
              child: const Icon(
                Icons.zoom_in_rounded,
                color: Colors.white,
                size: 20,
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
            return const Center(child: Icon(Icons.broken_image, color: Colors.red));
          },
        );
      } catch (e) {
        return const Center(child: Icon(Icons.broken_image, color: Colors.red));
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
          return const Center(child: Icon(Icons.broken_image, color: Colors.red));
        },
      );
    } else {
      final file = File(imageUrl.replaceFirst('file://', ''));
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Center(child: Icon(Icons.broken_image, color: Colors.red));
          },
        );
      } else {
        return const Center(child: Icon(Icons.broken_image, color: Colors.red));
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

  Widget _buildParentBookDiarySection(BuildContext context, AuthProvider authProvider, String Function(String) t) {
    final bookDiaryProvider = context.watch<BookDiaryProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final children = authProvider.children;

    if (children.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('👥', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                t('no_kids_msg'),
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF64748B),
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedChildId == null && children.isNotEmpty) {
      _selectedChildId = children.first.uid;
    }

    final selectedChild = children.firstWhere(
      (c) => c.uid == _selectedChildId,
      orElse: () => children.first,
    );

    final books = bookDiaryProvider.books.where((b) => b.childId == selectedChild.uid).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade200,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: children.length,
              itemBuilder: (context, index) {
                final child = children[index];
                final isSelected = child.uid == selectedChild.uid;
                final childGradient = AppColors.getThemeGradientByIndex(
                  child.themeIndex,
                  displayName: child.displayName,
                  avatarUrl: child.avatarUrl,
                );
                final childColor = AppColors.getThemeColorByIndex(
                  child.themeIndex,
                  displayName: child.displayName,
                  avatarUrl: child.avatarUrl,
                );
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedChildId = child.uid;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: isSelected ? childGradient : null,
                      color: isSelected
                          ? null
                          : (isDark ? childColor.withOpacity(0.18) : childColor.withOpacity(0.12)),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? childColor
                            : (isDark ? childColor.withOpacity(0.4) : childColor.withOpacity(0.3)),
                        width: isSelected ? 1.8 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: childColor.withOpacity(0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        AvatarWidget(
                          avatarUrl: child.avatarUrl,
                          radius: 12,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          child.displayName,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white : const Color(0xFF0F172A)),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: bookDiaryProvider.isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFF97316)))
              : books.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('📚', style: TextStyle(fontSize: 48)),
                            const SizedBox(height: 16),
                            Text(
                              t('no_books_msg').replaceAll(' nemáš ', ' nemá ').replaceAll('Prečítaj niečo a zapíš si to!', 'Keď niečo prečíta a zapíše, uvidíš to tu.'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 82),
                      itemCount: books.length,
                      itemBuilder: (context, index) {
                        final book = books[index];
                        return _buildParentBookCard(context, book, selectedChild, t);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildParentExerciseSection(BuildContext context, AuthProvider authProvider, String Function(String) t) {
    final exerciseProvider = context.watch<ExerciseProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final exercises = exerciseProvider.exercises;
    final isSk = Provider.of<LanguageProvider>(context).languageCode == 'sk';

    final textEmpty = isSk 
        ? 'Zatiaľ nie sú pridané žiadne cvičenia/rozcvičky. Pridajte nejaké pomocou tlačidla +.'
        : 'No exercise routines added yet. Add one using the + button.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            isSk ? '🏋️ Zoznam cvičení' : '🏋️ Warm-up Routines',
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
                              textEmpty,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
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
                                        const Icon(Icons.play_circle_outline_rounded, color: Colors.redAccent, size: 20),
                                        const SizedBox(width: 6),
                                        Text(
                                          isSk ? 'Prehrať video 🎥' : 'Play Video 🎥',
                                          style: const TextStyle(
                                            color: Colors.redAccent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const Divider(height: 24),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        children: authProvider.children.map((child) {
                                          final count = exercise.completions[child.uid]?.length ?? 0;
                                          final childColor = AppColors.getThemeColorByIndex(
                                            child.themeIndex,
                                            displayName: child.displayName,
                                            avatarUrl: child.avatarUrl,
                                          );
                                          return Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isDark ? childColor.withOpacity(0.18) : childColor.withOpacity(0.12),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(color: childColor.withOpacity(0.4)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AvatarWidget(avatarUrl: child.avatarUrl, radius: 10),
                                                const SizedBox(width: 6),
                                                Text(
                                                  "${child.displayName}: ${count}x",
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 20),
                                          onPressed: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => AddExerciseScreen(
                                                  familyId: exercise.familyId,
                                                  exerciseToEdit: exercise,
                                                ),
                                              ),
                                            );
                                          },
                                          tooltip: isSk ? 'Upraviť' : 'Edit',
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.all(8),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                          onPressed: () => _confirmDeleteExercise(context, exercise, isSk),
                                          tooltip: isSk ? 'Vymazať' : 'Delete',
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.all(8),
                                        ),
                                      ],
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

  void _confirmDeleteExercise(BuildContext context, ExerciseEntity exercise, bool isSk) {
    final isDark = context.read<ThemeProvider>().isDarkMode;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isSk ? 'Vymazať cvičenie?' : 'Delete Exercise?',
            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w900),
          ),
          content: Text(
            isSk 
                ? 'Naozaj chcete vymazať cvičenie "${exercise.title}"?'
                : 'Are you sure you want to delete "${exercise.title}"?',
            style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF475569)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(isSk ? 'Zrušiť' : 'Cancel', style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                try {
                  await Provider.of<ExerciseProvider>(context, listen: false).deleteExercise(exercise.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isSk ? 'Cvičenie bolo úspešne vymazané!' : 'Exercise deleted successfully!')),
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
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(isSk ? 'Vymazať' : 'Delete'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildParentBookCard(BuildContext context, BookEntity book, UserEntity child, String Function(String) t) {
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
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BookDetailScreen(
                    bookId: book.id,
                    initialBook: book,
                    isParentView: true,
                    readerName: child.displayName,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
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
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.author,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white60 : const Color(0xFF64748B),
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                            if (book.summaryRequested)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '📝 Čaká obsah',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.orange,
                                  ),
                                ),
                              ),
                            if (!book.isApproved)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '⏳ Čaká na schválenie',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.amber,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (!book.isApproved) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    await Provider.of<BookDiaryProvider>(context, listen: false).approveBook(book);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('✅ Knižka bola schválená!'),
                                          backgroundColor: Color(0xFF10B981),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.check_rounded, size: 16),
                                  label: const Text('Schváliť', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF10B981),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await Provider.of<BookDiaryProvider>(context, listen: false).deleteBook(book.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('❌ Návrh knižky bol zamietnutý.'),
                                          backgroundColor: Colors.redAccent,
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  label: const Text('Zamietnuť', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
                                    side: const BorderSide(color: Colors.redAccent),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showParentAddBookDialog(
    BuildContext context,
    AuthProvider authProvider,
    UserEntity? initialChild,
    String Function(String) t,
  ) {
    final children = authProvider.children;
    if (children.isEmpty) return;

    final isDark = context.read<ThemeProvider>().isDarkMode;
    final parent = authProvider.currentUser;
    final parentColor = AppColors.getThemeColorByIndex(
      parent?.themeIndex,
      displayName: parent?.displayName,
      avatarUrl: parent?.avatarUrl,
    );

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final pagesController = TextEditingController();
    final notesController = TextEditingController();
    String targetChildId = initialChild?.uid ?? 'all';
    bool isRequired = true;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
            final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
            final fieldFill = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
              ),
              title: Row(
                children: [
                  const Text('📚 ', style: TextStyle(fontSize: 22)),
                  Expanded(
                    child: Text(
                      'Pridať knižku na čítanie',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: textColor),
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: targetChildId,
                        dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'Pre koho',
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: [
                          const DropdownMenuItem(value: 'all', child: Text('👨‍👩‍👧‍👦 Všetky deti')),
                          ...children.map((c) => DropdownMenuItem(value: c.uid, child: Text(c.displayName))),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => targetChildId = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: titleController,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          labelText: 'Názov knižky *',
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zadaj názov knihy' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: authorController,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          labelText: 'Autor *',
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zadaj autora' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: pagesController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          labelText: 'Počet strán (voliteľné)',
                          hintText: 'napr. 160',
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Povinné čítanie',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: textColor),
                        ),
                        value: isRequired,
                        activeColor: parentColor,
                        onChanged: (v) => setDialogState(() => isRequired = v),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: notesController,
                        minLines: 2,
                        maxLines: 4,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          labelText: 'Poznámka / odporúčanie (voliteľné)',
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text('Zrušiť', style: TextStyle(color: subTextColor)),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.of(dialogCtx).pop();

                    final familyId = parent?.familyId ?? parent?.uid ?? '';
                    final totalPages = int.tryParse(pagesController.text.trim()) ?? 0;
                    final targets = targetChildId == 'all'
                        ? children
                        : children.where((c) => c.uid == targetChildId).toList();

                    final provider = Provider.of<BookDiaryProvider>(context, listen: false);
                    for (final c in targets) {
                      await provider.saveBook(
                        familyId: familyId,
                        childId: c.uid,
                        title: titleController.text.trim(),
                        author: authorController.text.trim(),
                        notes: notesController.text.trim(),
                        isRequired: isRequired,
                        totalPages: totalPages,
                        isApproved: true,
                      );
                    }

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('📚 Knižka bola pridaná do zoznamu čítania!'),
                          backgroundColor: Color(0xFF10B981),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Pridať', style: TextStyle(fontWeight: FontWeight.w900)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: parentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showParentBookReaderDialog(BuildContext context, BookEntity book, UserEntity child, String Function(String) t) {
    final isDark = context.read<ThemeProvider>().isDarkMode;
    final parent = context.read<AuthProvider>().currentUser;
    final parentColor = AppColors.getThemeColorByIndex(
      parent?.themeIndex,
      displayName: parent?.displayName,
      avatarUrl: parent?.avatarUrl,
    );
    showDialog(
      context: context,
      builder: (dialogContext) {
        final bool isRequired = book.isRequired;

        return Dialog(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            width: double.infinity,
            height: MediaQuery.of(context).size.height * 0.7,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161A26) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.author,
                            style: TextStyle(
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              color: isDark ? Colors.white70 : AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: isDark ? Colors.white70 : AppColors.textLight),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isRequired ? const Color(0xFFFFEBEE) : const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isRequired ? const Color(0xFFFFCDD2) : const Color(0xFFC8E6C9),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        isRequired ? t('required_badge') : t('optional_badge'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isRequired ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                    Text(
                      "${book.createdAt.day}.${book.createdAt.month}.${book.createdAt.year}",
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : AppColors.textLight),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  t('book_notes_label'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white70 : AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFFAF9F6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200, width: 0.8),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        book.notes,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white : AppColors.textDark,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await PrintHelper.printBookEntry(
                        book,
                        child.displayName,
                        isRequiredLabel: t('required_badge'),
                        isOptionalLabel: t('optional_badge'),
                        printedByLabel: t('score_label') == 'Skóre' ? 'Čitateľ: ' : 'Reader: ',
                        dateLabel: t('score_label') == 'Skóre' ? 'Dátum: ' : 'Date: ',
                      );
                    },
                    icon: const Icon(Icons.print_rounded, color: Colors.white),
                    label: Text(
                      t('print_btn'),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: parentColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDutiesSection(
    BuildContext context,
    TaskProvider taskProvider,
    AuthProvider authProvider,
    String selectedDateStr,
    String Function(String) t,
  ) {
    final isSk = context.read<LanguageProvider>().languageCode == 'sk';
    final activeDuties = taskProvider.tasks.where((task) {
      return task.taskType == 'duty' &&
          task.isActiveForDate(_selectedDate, authProvider.dayMode);
    }).toList();

    final filteredDuties = _selectedChildFilterId == null
        ? activeDuties
        : activeDuties.where((task) => task.assignedTo == 'all' || task.assignedTo == _selectedChildFilterId).toList();

    if (filteredDuties.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_ind_rounded, size: 48, color: AppColors.textLight.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              isSk ? 'Žiadna domáca výpomoc v ponuke' : 'No household help available',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: filteredDuties.length,
      itemBuilder: (context, index) {
        final duty = filteredDuties[index];
        final childList = authProvider.children.where((c) => c.uid == duty.assignedTo);
        final childName = childList.isNotEmpty ? childList.first.displayName : "Dieťa";

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isSk ? "Dostupná pre deti 🧹" : "Available 🧹",
                            style: TextStyle(
                              color: Colors.teal.shade800,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          duty.assignedTo == 'all'
                              ? (isSk ? "Priradené: Všetky deti" : "Assigned: All kids")
                              : "${t('assigned_to')}$childName",
                          style: const TextStyle(color: AppColors.textLight, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 18),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CreateTaskScreen(taskToEdit: duty),
                            ),
                          );
                        },
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        tooltip: "Upraviť úlohu",
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                        onPressed: () => _confirmDeleteTask(context, duty, t),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        tooltip: "Vymazať úlohu",
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.amber.shade200, width: 0.5),
                        ),
                        child: Text(
                          "+${duty.points} b",
                          style: TextStyle(color: Colors.amber.shade800, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                duty.title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
              ),
              if (duty.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  duty.description,
                  style: const TextStyle(fontSize: 13, color: AppColors.textLight),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildReviewSection(
    BuildContext context,
    List<TaskEntity> filteredChores,
    TaskProvider taskProvider,
    AuthProvider authProvider,
    String selectedDateStr,
    String Function(String) t,
  ) {
    final isSk = context.read<LanguageProvider>().languageCode == 'sk';

    final pendingChores = filteredChores.where((task) => task.getStatusForDate(selectedDateStr) == TaskStatus.completed).toList();

    final activeDuties = taskProvider.tasks.where((task) {
      if (task.taskType != 'duty') return false;
      return task.isActiveForDate(_selectedDate, authProvider.dayMode);
    }).toList();

    final pendingDutySubmissions = <Map<String, dynamic>>[];
    for (var duty in activeDuties) {
      final subs = duty.getDutySubmissionsForDate(selectedDateStr);
      for (var sub in subs) {
        if (sub.status == 'pending') {
          if (_selectedChildFilterId == null || sub.childId == _selectedChildFilterId) {
            pendingDutySubmissions.add({
              'duty': duty,
              'submission': sub,
            });
          }
        }
      }
    }

    if (pendingChores.isEmpty && pendingDutySubmissions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_outlined, size: 48, color: Colors.green.shade400),
            const SizedBox(height: 12),
            Text(
              isSk ? 'Všetko je skontrolované! 🎉' : 'All caught up! 🎉',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.9), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              isSk ? 'Žiadne úlohy nepodliehajú schváleniu.' : 'No tasks waiting for review.',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.7), fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      children: [
        if (pendingChores.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Text(
              isSk ? "Bežné úlohy na schválenie 📋" : "Regular Tasks Pending Review 📋",
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
          ),
          ...pendingChores.map((chore) => _buildTaskCard(context, chore, authProvider, selectedDateStr, t)),
          const SizedBox(height: 16),
        ],
        if (pendingDutySubmissions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Text(
              isSk ? "Domáca výpomoc na schválenie 🧹" : "Household Help Pending Review 🧹",
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
          ),
          ...pendingDutySubmissions.map((item) {
            final duty = item['duty'] as TaskEntity;
            final sub = item['submission'] as DutySubmission;

            final claimingChildList = authProvider.children.where((c) => c.uid == sub.childId);
            final claimingChildName = claimingChildList.isNotEmpty ? claimingChildList.first.displayName : "Dieťa";

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.shade100.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.parentPrimary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isSk ? "Domáca výpomoc 🧹" : "Household Help 🧹",
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.amber.shade300, width: 0.5),
                        ),
                        child: Text(
                          "+${sub.points} b",
                          style: TextStyle(color: Colors.amber.shade900, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    duty.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${isSk ? 'Odklika/la' : 'Submitted by'}: $claimingChildName",
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.parentPrimary, fontSize: 13),
                  ),
                  if (sub.note != null && sub.note!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "📝 \"${sub.note}\"",
                      style: TextStyle(color: Colors.grey.shade800, fontSize: 13, fontStyle: FontStyle.italic),
                    ),
                  ],
                  if (sub.proofImageUrl != null && sub.proofImageUrl!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        sub.proofImageUrl!,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => taskProvider.evaluateDutySubmission(duty.id, sub.id, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(isSk ? "Zamietnuť ❌" : "Reject ❌"),
                      ),
                      ElevatedButton(
                        onPressed: () => taskProvider.evaluateDutySubmission(duty.id, sub.id, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.parentPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(isSk ? "Schváliť (+${sub.points} b) ✅" : "Approve (+${sub.points} pts) ✅"),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildApprovedSection(
    BuildContext context,
    List<TaskEntity> filteredChores,
    TaskProvider taskProvider,
    AuthProvider authProvider,
    String selectedDateStr,
    String Function(String) t,
  ) {
    final isSk = context.read<LanguageProvider>().languageCode == 'sk';
    final approvedChores = filteredChores.where((task) => task.getStatusForDate(selectedDateStr) == TaskStatus.approved).toList();

    final activeDuties = taskProvider.tasks.where((task) {
      return task.taskType == 'duty' && task.isActiveForDate(_selectedDate, authProvider.dayMode);
    }).toList();

    final approvedDutySubmissions = <Map<String, dynamic>>[];
    for (var duty in activeDuties) {
      final subs = duty.getDutySubmissionsForDate(selectedDateStr);
      for (var sub in subs) {
        if (sub.status == 'approved') {
          if (_selectedChildFilterId == null || sub.childId == _selectedChildFilterId) {
            approvedDutySubmissions.add({
              'duty': duty,
              'submission': sub,
            });
          }
        }
      }
    }

    if (approvedChores.isEmpty && approvedDutySubmissions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.thumb_up_alt_outlined, size: 48, color: AppColors.textLight.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              isSk ? 'Zatiaľ žiadne schválené úlohy' : 'No approved tasks yet',
              style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      children: [
        if (approvedChores.isNotEmpty) ...[
          ...approvedChores.map((chore) => _buildTaskCard(context, chore, authProvider, selectedDateStr, t)),
        ],
        if (approvedDutySubmissions.isNotEmpty) ...[
          ...approvedDutySubmissions.map((item) {
            final duty = item['duty'] as TaskEntity;
            final sub = item['submission'] as DutySubmission;
            final claimingChildList = authProvider.children.where((c) => c.uid == sub.childId);
            final claimingChildName = claimingChildList.isNotEmpty ? claimingChildList.first.displayName : "Dieťa";

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.green.shade700,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isSk ? "Schválená výpomoc ✅" : "Approved Help ✅",
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        "+${sub.points} b",
                        style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    duty.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${isSk ? 'Schválené pre' : 'Approved for'}: $claimingChildName",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade800, fontSize: 13),
                  ),
                  if (sub.note != null && sub.note!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "📝 \"${sub.note}\"",
                      style: TextStyle(color: Colors.grey.shade800, fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildChildFilterRow(
    BuildContext context,
    AuthProvider authProvider,
    String Function(String) t,
  ) {
    final isSk = context.watch<LanguageProvider>().languageCode == 'sk';
    final children = authProvider.children;

    if (children.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            // "All" filter item
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedChildFilterId = null;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: _selectedChildFilterId == null
                      ? AppColors.parentPrimary.withOpacity(0.1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _selectedChildFilterId == null
                        ? AppColors.parentPrimary
                        : Colors.grey.shade200,
                    width: _selectedChildFilterId == null ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: _selectedChildFilterId == null ? AppColors.parentPrimary : Colors.grey.shade200,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.people_alt_rounded,
                        size: 14,
                        color: _selectedChildFilterId == null ? Colors.white : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isSk ? 'Všetci' : 'All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _selectedChildFilterId == null ? AppColors.parentPrimary : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Child filter items
            ...children.map((child) {
              final isSelected = _selectedChildFilterId == child.uid;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedChildFilterId = isSelected ? null : child.uid;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.parentPrimary.withOpacity(0.1)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.parentPrimary
                          : Colors.grey.shade200,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      AvatarWidget(
                        avatarUrl: child.avatarUrl,
                        radius: 12,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        child.displayName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? AppColors.parentPrimary : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildDutiesEvaluationSection(
    BuildContext context,
    TaskProvider taskProvider,
    AuthProvider authProvider,
    String Function(String) t,
  ) {
    final todayStr = DatabaseService.getTodayDateString();
    final activeDutiesToEvaluate = taskProvider.tasks.where((task) {
      return task.taskType == 'duty' &&
          task.isActiveForDate(DateTime.now(), authProvider.dayMode) &&
          task.getStatusForDate(todayStr) == TaskStatus.completed;
    }).toList();

    if (activeDutiesToEvaluate.isEmpty) {
      return const SizedBox.shrink();
    }

    final isSk = context.watch<LanguageProvider>().languageCode == 'sk';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.parentPrimary.withOpacity(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.parentPrimary.withOpacity(0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.cleaning_services_rounded, color: AppColors.parentPrimary),
                const SizedBox(width: 8),
                Text(
                  isSk ? "Domáca výpomoc na schválenie 🧹" : "Household Help Pending Approval 🧹",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activeDutiesToEvaluate.length,
              separatorBuilder: (_, __) => Divider(color: Colors.grey.shade200, height: 16),
              itemBuilder: (context, index) {
                final duty = activeDutiesToEvaluate[index];
                final completedByUid = duty.getCompletedByForDate(todayStr);
                final note = duty.getNoteForDate(todayStr);
                final childList = authProvider.children.where((c) => c.uid == completedByUid);
                final childName = childList.isNotEmpty ? childList.first.displayName : (completedByUid ?? "Dieťa");

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      duty.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${isSk ? 'Odklika/la' : 'Claimed by'}: $childName  •  +${duty.points} ${isSk ? 'bodov' : 'points'}",
                      style: const TextStyle(color: AppColors.parentPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          "📝 \"$note\"",
                          style: TextStyle(color: Colors.grey.shade800, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                    if (duty.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        duty.description,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => taskProvider.evaluateDuty(duty.id, completedByUid ?? duty.assignedTo, false, duty.points, dateStr: todayStr),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(isSk ? "Zamietnuť ❌" : "Reject ❌"),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => taskProvider.evaluateDuty(duty.id, completedByUid ?? duty.assignedTo, true, duty.points, dateStr: todayStr),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.parentPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(isSk ? "Schváliť (+${duty.points} b) ✅" : "Approve (+${duty.points} pts) ✅"),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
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

  void _showNotificationDialog(String message) {
    final parts = message.split(': ');
    final title = parts.isNotEmpty ? parts[0] : 'Upozornenie';
    final body = parts.length > 1 ? parts.sublist(1).join(': ') : message;
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final parent = Provider.of<AuthProvider>(context, listen: false).currentUser;
    final accentColor = AppColors.getThemeColorByIndex(
      parent?.themeIndex,
      displayName: parent?.displayName,
      avatarUrl: parent?.avatarUrl,
    );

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
                  color: accentColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_active_rounded,
                  color: accentColor,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white70 : AppColors.textLight,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _checkPendingDutiesReminder(List<TaskEntity> tasks) {
    final now = DateTime.now();
    if (now.hour < 18) return;

    final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final dayMode = authProvider.dayMode;

    final pendingDutiesCount = tasks.where((task) {
      if (task.taskType != 'duty') return false;
      if (!task.isActiveForDate(now, dayMode)) return false;
      
      final dateStrSlovak = "${now.day}.${now.month}.${now.year}";
      if (task.excludedDates.contains(dateStrSlovak)) return false;

      return task.getPendingDutySubmissions().isNotEmpty;
    }).fold<int>(0, (sum, task) => sum + task.getPendingDutySubmissions().length);

    if (pendingDutiesCount > 0) {
      _hasShownDutiesReminder = true;
      _showDutiesReminderDialog(pendingDutiesCount);
    }
  }

  void _showDutiesReminderDialog(int pendingCount) {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final isSk = langProvider.languageCode == 'sk';

    final title = isSk ? "Domáca výpomoc na schválenie 🧹" : "Household Help to Approve 🧹";
    final body = isSk
        ? "Máte ešte $pendingCount úloh domácej výpomoci čakajúcich na schválenie. Nezabudnite ich skontrolovať a schváliť!"
        : "You have $pendingCount household help tasks waiting for approval. Don't forget to review them!";
    final actionBtn = isSk ? "Ísť schváliť" : "Review Now";
    final laterBtn = isSk ? "Neskôr" : "Later";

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
                child: Icon(
                  Icons.assignment_late_rounded,
                  color: isDark ? Colors.orangeAccent : Colors.orange.shade700,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textLight,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        laterBtn,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        setState(() {
                          _currentIndex = 0;
                          _tabController.animateTo(3);
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.parentPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        actionBtn,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupedTaskList(BuildContext context, List<TaskEntity> tasksList, AuthProvider authProvider, String Function(String) t) {
    final List<DateTime> dates = _timeFilterMode == 'week' 
        ? _getWeekDays(_selectedDate)
        : _getMonthDays(_selectedDate);

    final List<DateTime> activeDatesWithTasks = dates.where((date) {
      return tasksList.any((task) => task.isActiveForDate(date, authProvider.dayMode));
    }).toList();

    if (activeDatesWithTasks.isEmpty) {
      return SingleChildScrollView(
        child: Column(
          children: [
            Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.checklist_rounded, size: 48, color: AppColors.textLight.withOpacity(0.5)),
                  const SizedBox(height: 12),
                  Text(
                    t('no_tasks_msg'),
                    style: TextStyle(color: AppColors.textLight.withOpacity(0.8), fontSize: 15),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: activeDatesWithTasks.length,
      itemBuilder: (context, index) {
        final date = activeDatesWithTasks[index];
        final dateStr = _getDateString(date);
        final dayTasks = tasksList.where((task) => task.isActiveForDate(date, authProvider.dayMode)).toList();

        dayTasks.sort((a, b) {
          final timeOrder = {'morning': 0, 'noon': 1, 'afternoon': 2, 'any': 3};
          final timeA = timeOrder[a.timeOfDay] ?? 3;
          final timeB = timeOrder[b.timeOfDay] ?? 3;
          if (timeA != timeB) {
            return timeA.compareTo(timeB);
          }
          final priorityOrder = {'high': 0, 'medium': 1, 'low': 2};
          final prioA = priorityOrder[a.priority] ?? 1;
          final prioB = priorityOrder[b.priority] ?? 1;
          return prioA.compareTo(prioB);
        });

        final formattedDate = "${date.day}.${date.month}. (${_getWeekdayName(date, t)})";

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Text(
                formattedDate,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: AppColors.parentPrimary,
                ),
              ),
            ),
            ...dayTasks.map((task) => _buildTaskCard(context, task, authProvider, dateStr, t)),
          ],
        );
      },
    );
  }

  Widget _buildDateHeaderSelector(BuildContext context, String Function(String) t) {
    final screenWidth = MediaQuery.of(context).size.width;
    final minRowWidth = screenWidth > 32 ? screenWidth - 32 : 320.0;

    if (_timeFilterMode == 'day') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: minRowWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDateMonthYear(_selectedDate, t),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark),
                    ),
                    const SizedBox(width: 12),
                    _buildTimeFilterSelector(t),
                  ],
                ),
              ),
            ),
          ),
          _buildWeekStrip(
            context,
            _selectedDate,
            (date) {
              setState(() {
                _selectedDate = date;
              });
            },
            AppColors.parentPrimary,
          ),
        ],
      );
    } else if (_timeFilterMode == 'week') {
      final weekDays = _getWeekDays(_selectedDate);
      final first = weekDays.first;
      final last = weekDays.last;
      final rangeText = "${first.day}.${first.month}. - ${last.day}.${last.month}.${last.year}";
      
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minRowWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                      onPressed: () {
                        setState(() {
                          _selectedDate = _selectedDate.subtract(const Duration(days: 7));
                        });
                      },
                    ),
                    Text(
                      rangeText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onPressed: () {
                        setState(() {
                          _selectedDate = _selectedDate.add(const Duration(days: 7));
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                _buildTimeFilterSelector(t),
              ],
            ),
          ),
        ),
      );
    } else {
      final monthsSk = ['Január', 'Február', 'Marec', 'Apríl', 'Máj', 'Jún', 'Júl', 'August', 'September', 'Október', 'November', 'December'];
      final monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
      final isSk = t('approve_btn') == 'Schváliť' || true;
      final monthName = isSk ? monthsSk[_selectedDate.month - 1] : monthsEn[_selectedDate.month - 1];
      final monthText = "$monthName ${_selectedDate.year}";
      
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minRowWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
                        });
                      },
                    ),
                    Text(
                      monthText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                _buildTimeFilterSelector(t),
              ],
            ),
          ),
        ),
      );
    }
  }

  Widget _buildTimeFilterSelector(String Function(String) t) {
    final isSk = t('approve_btn') == 'Schváliť' || true;
    final options = [
      {'id': 'day', 'label': isSk ? 'Deň' : 'Day'},
      {'id': 'week', 'label': isSk ? 'Týždeň' : 'Week'},
      {'id': 'month', 'label': isSk ? 'Mesiac' : 'Month'},
    ];
    
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSelected = _timeFilterMode == opt['id'];
          return GestureDetector(
            onTap: () {
              setState(() {
                _timeFilterMode = opt['id']!;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.parentPrimary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: AppColors.parentPrimary.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ] : null,
              ),
              child: Text(
                opt['label']!,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  List<DateTime> _getWeekDays(DateTime date) {
    final firstDayOfWeek = date.subtract(Duration(days: date.weekday - 1));
    return List.generate(7, (i) => firstDayOfWeek.add(Duration(days: i)));
  }

  List<DateTime> _getMonthDays(DateTime date) {
    final firstDayOfMonth = DateTime(date.year, date.month, 1);
    final lastDayOfMonth = DateTime(date.year, date.month + 1, 0);
    return List.generate(lastDayOfMonth.day, (i) => firstDayOfMonth.add(Duration(days: i)));
  }

  String _getWeekdayName(DateTime date, String Function(String) t) {
    final daysSk = {1: 'Pondelok', 2: 'Utorok', 3: 'Streda', 4: 'Štvrtok', 5: 'Piatok', 6: 'Sobota', 7: 'Nedeľa'};
    final daysEn = {1: 'Monday', 2: 'Tuesday', 3: 'Wednesday', 4: 'Thursday', 5: 'Friday', 6: 'Saturday', 7: 'Sunday'};
    final isSk = t('approve_btn') == 'Schváliť';
    return isSk ? (daysSk[date.weekday] ?? '') : (daysEn[date.weekday] ?? '');
  }

  String _formatDateMonthYear(DateTime date, String Function(String) t) {
    final monthsSk = ['Január', 'Február', 'Marec', 'Apríl', 'Máj', 'Jún', 'Júl', 'August', 'September', 'Október', 'November', 'December'];
    final monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final isSk = t('approve_btn') == 'Schváliť';
    final monthName = isSk ? monthsSk[date.month - 1] : monthsEn[date.month - 1];
    return "$monthName ${date.year}";
  }

  void _showParentQrDialog(BuildContext context, UserEntity parentUser, String? familyCode) {
    final qrData = "${familyCode ?? ''}:${parentUser.loginCode ?? ''}";
    final isSk = Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk';
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
          ),
          title: Column(
            children: [
              AvatarWidget(avatarUrl: parentUser.avatarUrl, radius: 26),
              const SizedBox(height: 8),
              Text(
                parentUser.displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 2),
              Text(
                isSk ? "Môj prihlasovací QR kód" : "My Login QR Code",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                  ],
                ),
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 200.0,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.parentPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "Kód rodiny: ${familyCode ?? ''}\nOsobný kód: ${parentUser.loginCode ?? ''}",
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.parentPrimary, height: 1.3),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isSk
                    ? "Naskenuj tento kód v aplikácii na inom počítači alebo mobile pre okamžité prihlásenie."
                    : "Scan this code in the app on another computer or phone for instant login.",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(isSk ? "Zavrieť" : "Close"),
            ),
          ],
        );
      },
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SliverAppBarDelegate(this.child);

  @override
  double get minExtent => 64.0;
  @override
  double get maxExtent => 64.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}
