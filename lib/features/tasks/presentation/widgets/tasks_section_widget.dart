import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/utils/task_icon_helper.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/family_login_screen.dart';
import '../../../auth/presentation/screens/member_profile_screen.dart';
import '../../../auth/presentation/widgets/avatar_widget.dart';
import '../../../parent/presentation/screens/create_task_screen.dart';
import '../../domain/entities/task_entity.dart';
import '../providers/task_provider.dart';

class TasksSectionWidget extends StatefulWidget {
  final bool isParentView;
  final UserEntity? selectedChild;

  const TasksSectionWidget({
    super.key,
    this.isParentView = false,
    this.selectedChild,
  });

  @override
  State<TasksSectionWidget> createState() => _TasksSectionWidgetState();
}

class _TasksSectionWidgetState extends State<TasksSectionWidget> {
  DateTime _selectedDate = DateTime.now();
  String _activeMainTab = 'moje'; // 'moje' vs 'vypomoc'
  String _activeSubStatus = 'urobit'; // 'urobit', 'kontrola', 'hotovo'
  String _calendarMode = 'day'; // 'day', 'week', 'month'
  String? _selectedChildFilterId; // null = all children, or child.uid
  String? _toastMessage;

  void _showToast(String message) {
    setState(() {
      _toastMessage = message;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _toastMessage == message) {
        setState(() {
          _toastMessage = null;
        });
      }
    });
  }

  String _getDateString(DateTime dt) {
    return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
  }

  String _getDayNameSk(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Po';
      case DateTime.tuesday:
        return 'Ut';
      case DateTime.wednesday:
        return 'St';
      case DateTime.thursday:
        return 'Št';
      case DateTime.friday:
        return 'Pi';
      case DateTime.saturday:
        return 'So';
      case DateTime.sunday:
        return 'Ne';
      default:
        return '';
    }
  }

  void _onFulfillTask(TaskEntity task, UserEntity activeChild) async {
    if (activeChild.isParent || widget.isParentView) {
      _showToast("ℹ️ Rodičia spravujú a schvaľujú úlohy. Úlohy plnia deti.");
      return;
    }

    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final dateStr = _getDateString(_selectedDate);

    // If task requires photo proof or subtasks checklist
    if (task.requiresPhotoProof || task.subTasks.isNotEmpty) {
      await _showFulfillDialog(task, activeChild);
      return;
    }

    if (task.taskType == 'duty') {
      await taskProvider.claimAndCompleteDuty(
        task.id,
        activeChild.uid,
        dateStr: dateStr,
      );
      _showToast("✅ \"${task.title}\" odoslané na kontrolu! (+${task.points} hviezd)");
    } else {
      await taskProvider.completeTask(
        task.id,
        dateStr: dateStr,
      );
      _showToast("✅ \"${task.title}\" odoslané na kontrolu! (+${task.points} hviezd)");
    }
  }

  Future<void> _showFulfillDialog(TaskEntity task, UserEntity activeChild) async {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDark = themeProvider.isDarkMode;
    final dateStr = _getDateString(_selectedDate);

    Map<String, bool> subTaskStatus = {};
    for (var s in task.subTasks) {
      subTaskStatus[s.id] = s.isCompleted;
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                TaskIconHelper.buildModernIconBadge(task.iconKey, title: task.title, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (task.description.isNotEmpty) ...[
                    Text(
                      task.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white.withOpacity(0.7) : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (task.subTasks.isNotEmpty) ...[
                    Text(
                      "📋 Kontrolný zoznam podúloh:",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...task.subTasks.map((st) {
                      final isChecked = subTaskStatus[st.id] ?? false;
                      final childColor = AppColors.getThemeColorByIndex(
                        activeChild.themeIndex,
                        displayName: activeChild.displayName,
                        avatarUrl: activeChild.avatarUrl,
                      );
                      return CheckboxListTile(
                        value: isChecked,
                        activeColor: childColor,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          st.title,
                          style: TextStyle(
                            fontSize: 14,
                            decoration: isChecked ? TextDecoration.lineThrough : null,
                            color: isDark ? Colors.white : const Color(0xFF1E293B),
                          ),
                        ),
                        onChanged: (val) {
                          setDialogState(() {
                            subTaskStatus[st.id] = val ?? false;
                          });
                        },
                      );
                    }),
                    const SizedBox(height: 14),
                  ],
                  if (task.requiresPhotoProof) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.getThemeColorByIndex(
                          activeChild.themeIndex,
                          displayName: activeChild.displayName,
                          avatarUrl: activeChild.avatarUrl,
                        ).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.getThemeColorByIndex(
                            activeChild.themeIndex,
                            displayName: activeChild.displayName,
                            avatarUrl: activeChild.avatarUrl,
                          ).withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Text("📷", style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Vyžaduje sa fotka ako dôkaz splnenia.",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  "Zrušiť",
                  style: TextStyle(color: isDark ? Colors.white.withOpacity(0.6) : Colors.grey.shade700),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.getThemeColorByIndex(
                    activeChild.themeIndex,
                    displayName: activeChild.displayName,
                    avatarUrl: activeChild.avatarUrl,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  // Update subtasks status
                  for (var st in task.subTasks) {
                    final isChecked = subTaskStatus[st.id] ?? false;
                    await taskProvider.toggleSubTaskStatus(task.id, st.id, isChecked, dateStr: dateStr);
                  }
                  if (task.taskType == 'duty') {
                    await taskProvider.claimAndCompleteDuty(
                      task.id,
                      activeChild.uid,
                      dateStr: dateStr,
                    );
                  } else {
                    await taskProvider.completeTask(
                      task.id,
                      dateStr: dateStr,
                    );
                  }
                  _showToast("✅ \"${task.title}\" odoslané na kontrolu! (+${task.points} hviezd)");
                },
                child: const Text(
                  "Odoslať na kontrolu 🚀",
                  style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    final currentUser = authProvider.currentUser;
    final activeChild = widget.selectedChild ?? currentUser;

    final List<DateTime> targetDates = _calendarMode == 'week'
        ? _getWeekDays(_selectedDate)
        : [_selectedDate];

    final targetChildId = _selectedChildFilterId;
    final childDayMode = authProvider.getDayModeForChild(targetChildId);

    // Active tasks filtered for targetDates, childDayMode, and selectedChildFilterId
    final activeTasks = taskProvider.tasks
        .where((t) {
          final isActive = targetDates.any((d) => t.isActiveForDate(d, childDayMode));
          if (!isActive) return false;
          if (_selectedChildFilterId == null) return true;
          return t.assignedTo == 'all' || t.assignedTo == _selectedChildFilterId;
        })
        .toList();

    // Separate chores vs duties
    final chores = activeTasks.where((t) => t.taskType == 'chore').toList();
    final duties = activeTasks.where((t) => t.taskType == 'duty').toList();

    // Check uncompleted mandatory tasks in chores
    final hasUncompletedMandatory = chores.any((t) {
      return targetDates.any((d) => t.isMandatory && t.getStatusForDate(_getDateString(d)) == TaskStatus.pending);
    });

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(left: 14, right: 14, top: 10, bottom: 82),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Top Greeting Bar (Only in parent view)
                  if (widget.isParentView) ...[
                    _buildTopGreetingBar(context, authProvider, activeChild, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 2. Score Hero Card (Only if parent inspecting a child)
                  if (widget.isParentView && activeChild != null && !activeChild.isParent) ...[
                    _buildScoreHeroCard(context, activeChild, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 3. Calendar Strip
                  _buildSchoolModeBannerAndCalendar(context, authProvider, isDark),
                  const SizedBox(height: 6),

                  // 3a. Add Task Button for Parent View (Below Calendar)
                  if (widget.isParentView || (currentUser?.isParent == true)) ...[
                    _buildAddTaskButton(context, authProvider, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 3b. Child Filter Bar for Parent View
                  if (widget.isParentView || (currentUser?.isParent == true)) ...[
                    _buildChildFilterBar(context, authProvider, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 4. Two Main Sub-Tabs (Moje úlohy vs Domáca výpomoc)
                  _buildMainSubTabs(authProvider, isDark),
                  const SizedBox(height: 6),

                  // 4b. Day Mode / School Mode Switcher (Per Child or All Children)
                  if (widget.isParentView || (currentUser?.isParent == true)) ...[
                    _buildDayModeSwitcher(context, authProvider, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 5. Warning Banner (if mandatory pending)
                  if (_activeMainTab == 'moje' && hasUncompletedMandatory) ...[
                    _buildWarningBanner(authProvider, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 6. Sub-Filters Bar (only for 'moje')
                  if (_activeMainTab == 'moje') ...[
                    _buildSubFiltersBar(authProvider, isDark),
                    const SizedBox(height: 6),
                  ],

                  // 7. Tasks List Stack Grouped by Time of Day or Date
                  _buildTasksStack(context, activeChild, chores, duties, targetDates, isDark),
                ],
              ),
            ),
          ),
        ),

        // Toast notification banner at bottom right
        if (_toastMessage != null)
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 20,
            right: 20,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  _toastMessage!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopGreetingBar(
    BuildContext context,
    AuthProvider authProvider,
    UserEntity? activeChild,
    bool isDark,
  ) {
    if (widget.isParentView || authProvider.currentUser?.isParent == true) {
      return const SizedBox.shrink();
    }

    final name = activeChild?.displayName ?? 'Julia';
    final avatarUrl = activeChild?.avatarUrl;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Left User Greeting
        Expanded(
          child: InkWell(
            onTap: activeChild != null
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MemberProfileScreen(member: activeChild),
                      ),
                    );
                  }
                : null,
            borderRadius: BorderRadius.circular(30),
            child: Row(
              children: [
                AvatarWidget(avatarUrl: avatarUrl, radius: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Ahoj, $name! 👋",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Right Bar Items
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Create Task Pill Button
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateTaskScreen()),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF97316).withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Text("➕", style: TextStyle(fontSize: 12)),
                      SizedBox(width: 4),
                      Text(
                        "Priradiť úlohu",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Streak Badge (Only for Children)
              if (activeChild != null && !activeChild.isParent) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF97316).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF97316).withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Text("🔥", style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 3),
                      Text(
                        "${activeChild.streakCount}",
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFB923C),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
              ],

              // Settings Profile Icon
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Text("⚙️", style: TextStyle(fontSize: 17)),
                onPressed: () {
                  if (activeChild != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => MemberProfileScreen(member: activeChild)),
                    );
                  }
                },
              ),

              // Logout / Switch Profile Icon
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Text("🚪", style: TextStyle(fontSize: 17)),
                onPressed: () async {
                  await authProvider.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const FamilyLoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScoreHeroCard(BuildContext context, UserEntity? activeChild, bool isDark) {
    if (activeChild == null || activeChild.isParent) {
      return const SizedBox.shrink();
    }
    final points = activeChild.points;
    final scoreTitle = widget.isParentView
        ? "SKÓRE (${activeChild.displayName.toUpperCase()})"
        : "MOJE CELKOVÉ SKÓRE";

    final childGradient = AppColors.getThemeGradientByIndex(
      activeChild.themeIndex,
      displayName: activeChild.displayName,
      avatarUrl: activeChild.avatarUrl,
    );
    final childColor = AppColors.getThemeColorByIndex(
      activeChild.themeIndex,
      displayName: activeChild.displayName,
      avatarUrl: activeChild.avatarUrl,
    );

    return Container(
      decoration: BoxDecoration(
        gradient: childGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: childColor.withOpacity(0.35),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                scoreTitle,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    "$points",
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "hviezd",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.22),
              border: Border.all(color: Colors.white.withOpacity(0.4)),
            ),
            child: const Center(
              child: Text("⭐", style: TextStyle(fontSize: 28)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddTaskButton(
    BuildContext context,
    AuthProvider authProvider,
    bool isDark,
  ) {
    final parent = authProvider.currentUser;
    final parentGradient = AppColors.getThemeGradientByIndex(
      parent?.themeIndex,
      displayName: parent?.displayName,
      avatarUrl: parent?.avatarUrl,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      width: double.infinity,
      height: 48,
      child: Container(
        decoration: BoxDecoration(
          gradient: parentGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: parentGradient.colors.first.withOpacity(0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateTaskScreen()),
              );
            },
            borderRadius: BorderRadius.circular(18),
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    "Priradiť novú úlohu",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const List<String> _monthsSk = [
    'Január', 'Február', 'Marec', 'Apríl', 'Máj', 'Jún',
    'Júl', 'August', 'September', 'Október', 'November', 'December'
  ];

  List<DateTime> _getWeekDays(DateTime date) {
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return List.generate(7, (i) => DateTime(monday.year, monday.month, monday.day + i));
  }

  List<DateTime> _getMonthDays(DateTime date) {
    final daysInMonth = DateTime(date.year, date.month + 1, 0).day;
    return List.generate(daysInMonth, (i) => DateTime(date.year, date.month, i + 1));
  }

  Widget _buildSchoolModeBannerAndCalendar(
    BuildContext context,
    AuthProvider authProvider,
    bool isDark,
  ) {
    final monthName = _monthsSk[_selectedDate.month - 1];
    final headerTitle = "$monthName ${_selectedDate.year}";

    final activeUser = authProvider.children.where((c) => c.uid == _selectedChildFilterId).firstOrNull ?? authProvider.currentUser;
    final activeGradient = AppColors.getThemeGradientByIndex(
      activeUser?.themeIndex,
      displayName: activeUser?.displayName,
      avatarUrl: activeUser?.avatarUrl,
    );
    final activeColor = AppColors.getThemeColorByIndex(
      activeUser?.themeIndex,
      displayName: activeUser?.displayName,
      avatarUrl: activeUser?.avatarUrl,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF3B82F6).withOpacity(0.4) : const Color(0xFFBAE6FD),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.25) : const Color(0xFF0284C7).withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Calendar Header: Month/Year + Navigation Arrows + Deň/Týždeň/Mesiac Selector
          Row(
            children: [
              // Month & Navigation Arrows
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          if (_calendarMode == 'day') {
                            _selectedDate = _selectedDate.subtract(const Duration(days: 5));
                          } else if (_calendarMode == 'week') {
                            _selectedDate = _selectedDate.subtract(const Duration(days: 7));
                          } else {
                            _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          size: 24,
                          color: isDark ? Colors.white : const Color(0xFF0369A1),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        headerTitle,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          if (_calendarMode == 'day') {
                            _selectedDate = _selectedDate.add(const Duration(days: 5));
                          } else if (_calendarMode == 'week') {
                            _selectedDate = _selectedDate.add(const Duration(days: 7));
                          } else {
                            _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 24,
                          color: isDark ? Colors.white : const Color(0xFF0369A1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Calendar View Mode Selector (Deň | Týždeň | Mesiac)
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFBAE6FD).withOpacity(0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildCalendarModePill('day', 'Deň', isDark, activeGradient),
                    _buildCalendarModePill('week', 'Týždeň', isDark, activeGradient),
                    _buildCalendarModePill('month', 'Mesiac', isDark, activeGradient),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. Calendar View Content based on _calendarMode
          if (_calendarMode == 'day')
            _buildDayStripView(isDark, activeGradient, activeColor)
          else if (_calendarMode == 'week')
            _buildWeekGridView(isDark, activeGradient, activeColor)
          else
            _buildMonthGridView(isDark, activeGradient, activeColor),
        ],
      ),
    );
  }

  Widget _buildCalendarModePill(String mode, String label, bool isDark, Gradient activeGradient) {
    final isSelected = _calendarMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _calendarMode = mode;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          gradient: isSelected ? activeGradient : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : const Color(0xFF0369A1)),
          ),
        ),
      ),
    );
  }

  Widget _buildDayStripView(bool isDark, Gradient activeGradient, Color activeColor) {
    final dates = List.generate(5, (i) => DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day - 2 + i));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: dates.map((date) {
        final isSelected = date.year == _selectedDate.year &&
            date.month == _selectedDate.month &&
            date.day == _selectedDate.day;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDate = date;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 64,
                decoration: BoxDecoration(
                  gradient: isSelected ? activeGradient : null,
                  color: isSelected
                      ? null
                      : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? activeColor
                        : (isDark ? Colors.white.withOpacity(0.18) : const Color(0xFFCBD5E1)),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: activeColor.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getDayNameSk(date.weekday),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white.withOpacity(0.8) : const Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${date.day}",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white : const Color(0xFF0F172A)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWeekGridView(bool isDark, Gradient activeGradient, Color activeColor) {
    final weekDays = _getWeekDays(_selectedDate);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: weekDays.map((date) {
        final isSelected = date.year == _selectedDate.year &&
            date.month == _selectedDate.month &&
            date.day == _selectedDate.day;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDate = date;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 64,
                decoration: BoxDecoration(
                  gradient: isSelected ? activeGradient : null,
                  color: isSelected
                      ? null
                      : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? activeColor
                        : (isDark ? Colors.white.withOpacity(0.18) : const Color(0xFFCBD5E1)),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: activeColor.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getDayNameSk(date.weekday),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white.withOpacity(0.8) : const Color(0xFF475569)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${date.day}",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white : const Color(0xFF0F172A)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMonthGridView(bool isDark, Gradient activeGradient, Color activeColor) {
    final days = _getMonthDays(_selectedDate);
    final firstWeekday = days.first.weekday; // 1 = Monday, 7 = Sunday
    final leadingEmpty = firstWeekday - 1;

    final weekDaysHeader = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];
    final totalItems = leadingEmpty + days.length;
    final rowCount = (totalItems / 7).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Weekday names row
        Row(
          children: weekDaysHeader
              .map(
                (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white.withOpacity(0.7) : const Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),

        // Grid rows generated explicitly
        ...List.generate(rowCount, (rowIndex) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: List.generate(7, (colIndex) {
                final index = rowIndex * 7 + colIndex;
                if (index < leadingEmpty || index >= totalItems) {
                  return const Expanded(child: SizedBox(height: 30));
                }
                final date = days[index - leadingEmpty];
                final isSelected = date.year == _selectedDate.year &&
                    date.month == _selectedDate.month &&
                    date.day == _selectedDate.day;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDate = date;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 30,
                        decoration: BoxDecoration(
                          gradient: isSelected ? activeGradient : null,
                          color: isSelected
                              ? null
                              : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? activeColor
                                : (isDark ? Colors.white.withOpacity(0.15) : const Color(0xFFCBD5E1)),
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: activeColor.withOpacity(0.4),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            "${date.day}",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark ? Colors.white : const Color(0xFF0F172A)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildChildFilterBar(
    BuildContext context,
    AuthProvider authProvider,
    bool isDark,
  ) {
    final children = authProvider.children;
    if (children.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          // "Všetci" Filter Pill
          Builder(
            builder: (context) {
              final parent = authProvider.currentUser;
              final parentGradient = AppColors.getThemeGradientByIndex(
                parent?.themeIndex,
                displayName: parent?.displayName,
                avatarUrl: parent?.avatarUrl,
              );
              final parentColor = AppColors.getThemeColorByIndex(
                parent?.themeIndex,
                displayName: parent?.displayName,
                avatarUrl: parent?.avatarUrl,
              );

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedChildFilterId = null;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    gradient: _selectedChildFilterId == null ? parentGradient : null,
                    color: _selectedChildFilterId == null
                        ? null
                        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _selectedChildFilterId == null
                          ? parentColor
                          : (isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                    ),
                    boxShadow: _selectedChildFilterId == null
                        ? [
                            BoxShadow(
                              color: parentColor.withOpacity(0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            )
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_alt_rounded,
                        size: 16,
                        color: _selectedChildFilterId == null
                            ? Colors.white
                            : (isDark ? Colors.white70 : const Color(0xFF475569)),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Všetci",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: _selectedChildFilterId == null
                              ? Colors.white
                              : (isDark ? Colors.white : const Color(0xFF0F172A)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Individual Child Pills
          ...children.map((child) {
            final isSelected = _selectedChildFilterId == child.uid;
            final avatarPath = child.avatarUrl;
            final themeGradient = AppColors.getThemeGradientByIndex(
              child.themeIndex,
              displayName: child.displayName,
              avatarUrl: child.avatarUrl,
            );
            final themeColor = AppColors.getThemeColorByIndex(
              child.themeIndex,
              displayName: child.displayName,
              avatarUrl: child.avatarUrl,
            );

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedChildFilterId = isSelected ? null : child.uid;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  gradient: isSelected ? themeGradient : null,
                  color: isSelected
                      ? null
                      : (isDark ? themeColor.withOpacity(0.18) : themeColor.withOpacity(0.12)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? themeColor
                        : (isDark ? themeColor.withOpacity(0.4) : themeColor.withOpacity(0.3)),
                    width: isSelected ? 1.8 : 1.0,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: themeColor.withOpacity(0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarWidget(avatarUrl: avatarPath, radius: 11),
                    const SizedBox(width: 6),
                    Text(
                      child.displayName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white : const Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withOpacity(0.25)
                            : (isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.06)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "${child.points}🌟",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white70 : const Color(0xFF334155)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMainSubTabs(AuthProvider authProvider, bool isDark) {
    final activeUser = authProvider.children.where((c) => c.uid == _selectedChildFilterId).firstOrNull ?? authProvider.currentUser;
    final activeGradient = AppColors.getThemeGradientByIndex(
      activeUser?.themeIndex,
      displayName: activeUser?.displayName,
      avatarUrl: activeUser?.avatarUrl,
    );
    final activeColor = AppColors.getThemeColorByIndex(
      activeUser?.themeIndex,
      displayName: activeUser?.displayName,
      avatarUrl: activeUser?.avatarUrl,
    );

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _activeMainTab = 'moje'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 52,
              decoration: BoxDecoration(
                gradient: _activeMainTab == 'moje' ? activeGradient : null,
                color: _activeMainTab == 'moje'
                    ? null
                    : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _activeMainTab == 'moje'
                      ? activeColor
                      : (isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
                ),
                boxShadow: _activeMainTab == 'moje'
                    ? [
                        BoxShadow(
                          color: activeColor.withOpacity(0.4),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  "📑 Moje úlohy",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _activeMainTab == 'moje'
                        ? Colors.white
                        : (isDark ? Colors.white.withOpacity(0.7) : const Color(0xFF1E293B)),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _activeMainTab = 'vypomoc'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 52,
              decoration: BoxDecoration(
                gradient: _activeMainTab == 'vypomoc' ? activeGradient : null,
                color: _activeMainTab == 'vypomoc'
                    ? null
                    : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _activeMainTab == 'vypomoc'
                      ? activeColor
                      : (isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
                ),
                boxShadow: _activeMainTab == 'vypomoc'
                    ? [
                        BoxShadow(
                          color: activeColor.withOpacity(0.4),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  "🧹 Domáca výpomoc ⚡",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _activeMainTab == 'vypomoc'
                        ? Colors.white
                        : (isDark ? Colors.white.withOpacity(0.7) : const Color(0xFF1E293B)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayModeSwitcher(
    BuildContext context,
    AuthProvider authProvider,
    bool isDark,
  ) {
    final selectedChildId = _selectedChildFilterId;
    final isSk = Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk';
    final children = authProvider.children;

    final modeLabels = {
      'school': isSk ? '🎓 Školský' : '🎓 School',
      'vacation': isSk ? '🌴 Prázdniny' : '🌴 Vacation',
      'sick': isSk ? '🤒 Choroba' : '🤒 Sick',
      'auto': isSk ? '⚡ Auto' : '⚡ Auto',
    };

    final modeColors = {
      'school': const Color(0xFF0284C7),
      'vacation': const Color(0xFFF97316),
      'sick': const Color(0xFFEF4444),
      'auto': const Color(0xFF8B5CF6),
    };

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.14) : const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.2) : Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showModeSettingsModal(context, authProvider),
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.1) : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 16,
                            color: isDark ? Colors.white : const Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isSk ? "Režim rozvrhu dňa" : "Schedule Mode",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: isDark ? Colors.white : const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: AppColors.getThemeGradientByIndex(
                          authProvider.currentUser?.themeIndex,
                          displayName: authProvider.currentUser?.displayName,
                          avatarUrl: authProvider.currentUser?.avatarUrl,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.getThemeColorByIndex(
                              authProvider.currentUser?.themeIndex,
                              displayName: authProvider.currentUser?.displayName,
                              avatarUrl: authProvider.currentUser?.avatarUrl,
                            ).withOpacity(0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isSk ? "Nastaviť ⚙️" : "Configure ⚙️",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Mode summary status chips
                if (selectedChildId != null) ...[
                  // Specific child mode chip
                  Builder(builder: (_) {
                    final child = children.where((c) => c.uid == selectedChildId).firstOrNull;
                    final modeKey = authProvider.getRawDayModeForChild(selectedChildId);
                    final modeLabel = modeLabels[modeKey] ?? modeKey;
                    final modeColor = modeColors[modeKey] ?? Colors.blue;
                    final childName = child?.displayName ?? (isSk ? "Dieťa" : "Child");

                    return Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: modeColor.withOpacity(isDark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: modeColor.withOpacity(0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "$childName: ",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                                ),
                              ),
                              Text(
                                modeLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: modeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  })
                ] else ...[
                  // All kids mode summary
                  Builder(builder: (_) {
                    if (children.isEmpty) {
                      final modeKey = authProvider.rawDayMode;
                      final modeLabel = modeLabels[modeKey] ?? modeKey;
                      final modeColor = modeColors[modeKey] ?? Colors.blue;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: modeColor.withOpacity(isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: modeColor.withOpacity(0.5)),
                        ),
                        child: Text(
                          "$modeLabel ${isSk ? '(Všetci)' : '(All)'}",
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: modeColor),
                        ),
                      );
                    }

                    // Check if all children have the exact same mode
                    final firstMode = authProvider.getRawDayModeForChild(children.first.uid);
                    final allSame = children.every((c) => authProvider.getRawDayModeForChild(c.uid) == firstMode);

                    if (allSame) {
                      final modeLabel = modeLabels[firstMode] ?? firstMode;
                      final modeColor = modeColors[firstMode] ?? Colors.blue;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: modeColor.withOpacity(isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: modeColor.withOpacity(0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isSk ? "Všetky deti: " : "All kids: ",
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isDark ? Colors.white70 : const Color(0xFF475569)),
                            ),
                            Text(
                              modeLabel,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: modeColor),
                            ),
                          ],
                        ),
                      );
                    } else {
                      // Mixed per-child modes
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: children.map((c) {
                          final cModeKey = authProvider.getRawDayModeForChild(c.uid);
                          final cModeLabel = modeLabels[cModeKey] ?? cModeKey;
                          final cModeColor = modeColors[cModeKey] ?? Colors.blue;
                          final childColor = AppColors.getThemeColorByIndex(c.themeIndex, displayName: c.displayName, avatarUrl: c.avatarUrl);

                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: childColor.withOpacity(0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(color: childColor, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "${c.displayName}: ",
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isDark ? Colors.white70 : const Color(0xFF334155)),
                                ),
                                Text(
                                  cModeLabel,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: cModeColor),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    }
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showModeSettingsModal(BuildContext context, AuthProvider authProvider) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDark = themeProvider.isDarkMode;
    final isSk = Provider.of<LanguageProvider>(context, listen: false).languageCode == 'sk';

    final modes = [
      {
        'id': 'school',
        'icon': '🎓',
        'title': isSk ? 'Školský režim' : 'School Mode',
        'desc': isSk ? 'Bežné denné povinnosti a školské úlohy' : 'Regular school duties and tasks',
        'color': const Color(0xFF0284C7),
      },
      {
        'id': 'vacation',
        'icon': '🌴',
        'title': isSk ? 'Prázdniny / Víkend' : 'Vacation / Weekend',
        'desc': isSk ? 'Víkendový režim bez povinných školských úloh' : 'Weekend mode without school tasks',
        'color': const Color(0xFFF97316),
      },
      {
        'id': 'sick',
        'icon': '🤒',
        'title': isSk ? 'Choroba' : 'Sick Mode',
        'desc': isSk ? 'Pozastaví povinné úlohy počas choroby' : 'Pauses mandatory tasks during illness',
        'color': const Color(0xFFEF4444),
      },
      {
        'id': 'auto',
        'icon': '⚡',
        'title': isSk ? 'Automatický' : 'Automatic',
        'desc': isSk ? 'Režim sa mení automaticky podľa vikendov' : 'Auto switches mode based on weekend',
        'color': const Color(0xFF8B5CF6),
      },
    ];

    final childModes = [
      ...modes,
      {
        'id': 'kindergarten',
        'icon': '🧸',
        'title': isSk ? 'Škôlka' : 'Kindergarten',
        'desc': isSk ? 'Zjednodušený režim (úlohy, odmeny, rozcvička)' : 'Simplified mode (tasks, rewards, workout)',
        'color': const Color(0xFF10B981),
      },
      {
        'id': 'baby',
        'icon': '👶',
        'title': isSk ? 'Nemluvňa' : 'Baby',
        'desc': isSk ? 'Bez bodov a bez úloh' : 'No points and no tasks',
        'color': const Color(0xFFEC4899),
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return Consumer<AuthProvider>(
          builder: (context, auth, _) {
            final children = auth.children;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2235) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Handle Bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text("⚙️ ", style: TextStyle(fontSize: 20)),
                            Text(
                              isSk ? "Nastavenie Režimov Rozvrhu" : "Schedule Mode Settings",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: isDark ? Colors.white : const Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
                          onPressed: () => Navigator.of(modalContext).pop(),
                        ),
                      ],
                    ),
                    Text(
                      isSk
                          ? "Nastavte režim pre celú rodinu naraz, alebo priraďte každému dieťaťu individuálny režim."
                          : "Set mode for all kids together or configure individual mode per child.",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // SECTION 1: Všetci naraz
                    Text(
                      isSk ? "🌐 HROMADNÝ REŽIM (PRE VŠETKY DETI)" : "🌐 BULK MODE (FOR ALL KIDS)",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: isDark ? Colors.white70 : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Column(
                      children: modes.map((m) {
                        final modeId = m['id'] as String;
                        final icon = m['icon'] as String;
                        final title = m['title'] as String;
                        final desc = m['desc'] as String;
                        final color = m['color'] as Color;

                        // Check if all children have this mode
                        final isAllSelected = children.isNotEmpty &&
                            children.every((c) => auth.getRawDayModeForChild(c.uid) == modeId);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isAllSelected
                                ? color.withOpacity(isDark ? 0.25 : 0.12)
                                : (isDark ? Colors.white.withOpacity(0.04) : const Color(0xFFF8FAFC)),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isAllSelected ? color : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                              width: isAllSelected ? 2.0 : 1.0,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              auth.updateDayModeForChild(null, modeId);
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  Text(icon, style: const TextStyle(fontSize: 22)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            color: isAllSelected ? color : (isDark ? Colors.white : const Color(0xFF1E293B)),
                                          ),
                                        ),
                                        Text(
                                          desc,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isAllSelected)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: color,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isSk ? "Všetky deti ✓" : "All kids ✓",
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // SECTION 2: Per-child individual selection
                    if (children.isNotEmpty) ...[
                      Text(
                        isSk ? "🧒 INDIVIDUÁLNY REŽIM PRE KAŽDÉ DIEŤA" : "🧒 INDIVIDUAL PER-CHILD MODE",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: isDark ? Colors.white70 : const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 10),

                      Column(
                        children: children.map((child) {
                          final childMode = auth.getRawDayModeForChild(child.uid);
                          final avatarPath = TaskIconHelper.get3dImageAsset(null) ?? 'assets/images/3d_slider/${child.displayName.toLowerCase()}_3d.png';
                          final childColor = AppColors.getThemeColorByIndex(child.themeIndex, displayName: child.displayName, avatarUrl: child.avatarUrl);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withOpacity(0.04) : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: childColor.withOpacity(0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ClipOval(
                                      child: Image.asset(
                                        avatarPath,
                                        width: 26,
                                        height: 26,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => CircleAvatar(
                                          radius: 13,
                                          backgroundColor: childColor,
                                          child: Text(child.displayName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      child.displayName,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Compact mode pills for this child (includes Škôlka & Nemluvňa)
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: childModes.map((m) {
                                    final modeId = m['id'] as String;
                                    final icon = m['icon'] as String;
                                    final title = m['title'] as String;
                                    final color = m['color'] as Color;
                                    final isSelected = childMode == modeId;

                                    return InkWell(
                                      onTap: () {
                                        auth.updateDayModeForChild(child.uid, modeId);
                                      },
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: isSelected ? color : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: isSelected ? color : (isDark ? Colors.white12 : Colors.grey.shade300),
                                          ),
                                          boxShadow: isSelected
                                              ? [
                                                  BoxShadow(
                                                    color: color.withOpacity(0.35),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : [],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(icon, style: const TextStyle(fontSize: 13)),
                                            const SizedBox(width: 4),
                                            Text(
                                              title.split(' ').first,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],

                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.of(modalContext).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? Colors.white.withOpacity(0.12) : const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(
                        isSk ? "Hotovo" : "Done",
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                    ),
                    SizedBox(height: MediaQuery.of(modalContext).padding.bottom + 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildWarningBanner(AuthProvider authProvider, bool isDark) {
    String warningMessage = "Pozor! Máš dnes ešte nesplnené povinné úlohy!";

    if (widget.isParentView || authProvider.currentUser?.isParent == true) {
      final dateStr = _getDateString(_selectedDate);
      final kidsWithPending = <String>[];

      for (final child in authProvider.children) {
        if (_selectedChildFilterId != null && _selectedChildFilterId != child.uid) {
          continue;
        }
        final childDayMode = authProvider.getDayModeForChild(child.uid);
        final hasPendingForChild = Provider.of<TaskProvider>(context, listen: false).tasks.any((t) {
          final isAssigned = t.assignedTo == 'all' || t.assignedTo == child.uid;
          final isActive = t.isActiveForDate(_selectedDate, childDayMode);
          final isPending = t.isMandatory && t.getStatusForDate(dateStr) == TaskStatus.pending;
          return isAssigned && isActive && isPending;
        });

        if (hasPendingForChild) {
          kidsWithPending.add(child.displayName);
        }
      }

      if (kidsWithPending.isNotEmpty) {
        final namesStr = kidsWithPending.join(", ");
        final verb = kidsWithPending.length > 1 ? "majú" : "má";
        warningMessage = "Pozor! $namesStr $verb dnes ešte nesplnené povinné úlohy!";
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Text("⚠️", style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              warningMessage,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubFiltersBar(AuthProvider authProvider, bool isDark) {
    final activeUser = authProvider.children.where((c) => c.uid == _selectedChildFilterId).firstOrNull ?? authProvider.currentUser;
    final activeGradient = AppColors.getThemeGradientByIndex(
      activeUser?.themeIndex,
      displayName: activeUser?.displayName,
      avatarUrl: activeUser?.avatarUrl,
    );
    final activeColor = AppColors.getThemeColorByIndex(
      activeUser?.themeIndex,
      displayName: activeUser?.displayName,
      avatarUrl: activeUser?.avatarUrl,
    );

    return Row(
      children: [
        _buildSubFilterBtn('urobit', '📑 Urobiť', isDark, activeGradient, activeColor),
        const SizedBox(width: 8),
        _buildSubFilterBtn('kontrola', '⌛ Na kontrolu', isDark, activeGradient, activeColor),
        const SizedBox(width: 8),
        _buildSubFilterBtn('hotovo', '⭐ Hotovo', isDark, activeGradient, activeColor),
      ],
    );
  }

  Widget _buildSubFilterBtn(String statusKey, String label, bool isDark, Gradient activeGradient, Color activeColor) {
    final isActive = _activeSubStatus == statusKey;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeSubStatus = statusKey),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 42,
          decoration: BoxDecoration(
            gradient: isActive ? activeGradient : null,
            color: isActive
                ? null
                : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive
                  ? activeColor
                  : (isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade300),
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: activeColor.withOpacity(0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isActive
                    ? Colors.white
                    : (isDark ? Colors.white.withOpacity(0.7) : const Color(0xFF475569)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTasksStack(
    BuildContext context,
    UserEntity? activeChild,
    List<TaskEntity> chores,
    List<TaskEntity> duties,
    List<DateTime> targetDates,
    bool isDark,
  ) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);

    if (_calendarMode == 'day' || _calendarMode == 'month') {
      final dateStr = _getDateString(_selectedDate);
      return _buildSingleDayTasksStack(context, activeChild, chores, duties, dateStr, isDark, taskProvider);
    }

    // Week or Month Mode: Group tasks date by date
    final List<Widget> dateSections = [];

    for (final date in targetDates) {
      final dateStr = _getDateString(date);
      final dayActiveTasks = taskProvider.tasks.where((t) {
        if (!t.isActiveForDate(date, Provider.of<AuthProvider>(context, listen: false).dayMode)) return false;
        if (_selectedChildFilterId == null) return true;
        return t.assignedTo == 'all' || t.assignedTo == _selectedChildFilterId;
      }).toList();

      final dayChores = dayActiveTasks.where((t) => t.taskType == 'chore').toList();
      final dayDuties = dayActiveTasks.where((t) => t.taskType == 'duty').toList();

      List<TaskEntity> filtered = [];
      if (_activeMainTab == 'moje') {
        filtered = dayChores.where((t) {
          final st = t.getStatusForDate(dateStr);
          if (_activeSubStatus == 'urobit') return st == TaskStatus.pending;
          if (_activeSubStatus == 'kontrola') return st == TaskStatus.completed;
          if (_activeSubStatus == 'hotovo') return st == TaskStatus.approved;
          return true;
        }).toList();
      } else {
        filtered = dayDuties;
      }

      if (filtered.isNotEmpty) {
        final dayName = _getDayNameSk(date.weekday);
        final formattedHeader = "🗓️ $dayName ${date.day}.${date.month}.${date.year}";

        dateSections.add(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 14, bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF3B82F6).withOpacity(0.2) : const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? const Color(0xFF3B82F6).withOpacity(0.4) : const Color(0xFF93C5FD),
                    ),
                  ),
                  child: Text(
                    formattedHeader,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                    ),
                  ),
                ),
              ),
              Column(
                children: filtered.map((task) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildTaskCard(context, task, activeChild, dateStr, isDark, taskProvider),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      }
    }

    if (dateSections.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
          ),
        ),
        child: Center(
          child: Text(
            "Žiadne úlohy v zvolenom období.",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white.withOpacity(0.5) : const Color(0xFF64748B),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: dateSections,
    );
  }

  Widget _buildSingleDayTasksStack(
    BuildContext context,
    UserEntity? activeChild,
    List<TaskEntity> chores,
    List<TaskEntity> duties,
    String dateStr,
    bool isDark,
    TaskProvider taskProvider,
  ) {
    List<TaskEntity> filtered = [];
    if (_activeMainTab == 'moje') {
      filtered = chores.where((t) {
        final st = t.getStatusForDate(dateStr);
        if (_activeSubStatus == 'urobit') return st == TaskStatus.pending;
        if (_activeSubStatus == 'kontrola') return st == TaskStatus.completed;
        if (_activeSubStatus == 'hotovo') return st == TaskStatus.approved;
        return true;
      }).toList();
    } else {
      filtered = duties;
    }

    if (filtered.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
          ),
        ),
        child: Center(
          child: Text(
            "Žiadne úlohy v tejto sekcii.",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white.withOpacity(0.5) : const Color(0xFF64748B),
            ),
          ),
        ),
      );
    }

    // Group by timeOfDay
    final Map<String, List<TaskEntity>> groups = {};
    for (var t in filtered) {
      String gName = 'Hocikedy';
      if (_activeMainTab == 'vypomoc') {
        gName = 'Dostupná výpomoc 🧹';
      } else {
        if (t.timeOfDay == 'morning') gName = 'Doobeda';
        else if (t.timeOfDay == 'noon') gName = 'Na obed';
        else if (t.timeOfDay == 'afternoon') gName = 'Poobede';
        else gName = 'Hocikedy';
      }
      groups.putIfAbsent(gName, () => []).add(t);
    }
    const timeOrder = {
      'Doobeda': 0,
      'Na obed': 1,
      'Poobede': 2,
      'Hocikedy': 3,
      'Dostupná výpomoc 🧹': 4,
    };

    final sortedEntries = groups.entries.toList()
      ..sort((a, b) {
        final orderA = timeOrder[a.key] ?? 99;
        final orderB = timeOrder[b.key] ?? 99;
        return orderA.compareTo(orderB);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sortedEntries.map((entry) {
        final groupTitle = entry.key;
        final groupTasks = entry.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group Title Heading
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 6, bottom: 6),
              child: Row(
                children: [
                  Text(
                    groupTitle.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: isDark ? Colors.white.withOpacity(0.87) : const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "${groupTasks.length}",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Group Tasks List
            Column(
              children: groupTasks.map((task) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildTaskCard(context, task, activeChild, dateStr, isDark, taskProvider),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildTaskCard(
    BuildContext context,
    TaskEntity task,
    UserEntity? activeChild,
    String dateStr,
    bool isDark,
    TaskProvider taskProvider,
  ) {
    final status = task.getStatusForDate(dateStr);
    final isDuty = task.taskType == 'duty';

    Color cardBgColor;
    Color cardBorderColor;
    if (task.priority == 'high') {
      cardBgColor = isDark ? const Color(0xFFEF4444).withOpacity(0.14) : const Color(0xFFFEF2F2);
      cardBorderColor = isDark ? const Color(0xFFEF4444).withOpacity(0.38) : const Color(0xFFFCA5A5);
    } else if (task.priority == 'medium') {
      cardBgColor = isDark ? const Color(0xFFF59E0B).withOpacity(0.12) : const Color(0xFFFFFBEB);
      cardBorderColor = isDark ? const Color(0xFFF59E0B).withOpacity(0.32) : const Color(0xFFFDE68A);
    } else {
      cardBgColor = isDark ? const Color(0xFF3B82F6).withOpacity(0.09) : const Color(0xFFF0F9FF);
      cardBorderColor = isDark ? const Color(0xFF3B82F6).withOpacity(0.28) : const Color(0xFFBAE6FD);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cardBorderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.25) : cardBorderColor.withOpacity(0.2),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left 3D Icon Badge
          TaskIconHelper.buildModernIconBadge(task.iconKey, title: task.title, size: 46),
          const SizedBox(width: 10),

          // Details Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    task.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white.withOpacity(0.6) : const Color(0xFF64748B),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (task.requiresPhotoProof) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text("📷", style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          "Vyžaduje fotku ako dôkaz",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white.withOpacity(0.5) : const Color(0xFF94A3B8),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Right Content: Points & Action Button
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Points Pill & Parent Actions (Edit / Delete)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isParentView) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CreateTaskScreen(taskToEdit: task),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.edit_outlined, size: 18, color: Colors.blueAccent),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _confirmDeleteTask(context, task, dateStr, taskProvider),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
                    ),
                    child: Text(
                      "+${task.points} 🌟",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Action Button / Status Badge
              if (widget.isParentView && status == TaskStatus.completed) ...[
                // Parent approval controls
                Row(
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () async {
                        final targetChildId = task.assignedTo.isNotEmpty ? task.assignedTo : (activeChild?.uid ?? '');
                        if (targetChildId.isNotEmpty) {
                          await taskProvider.approveTask(task.id, targetChildId, task.points, dateStr: dateStr);
                          _showToast("✅ Úloha \"${task.title}\" bola schválená!");
                        }
                      },
                      child: const Text("Schváliť", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                    ),
                  ],
                ),
              ] else if (status == TaskStatus.approved) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5)),
                  ),
                  child: const Text(
                    "⭐ Hotovo",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                  ),
                ),
              ] else if (status == TaskStatus.completed) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.5)),
                  ),
                  child: const Text(
                    "⌛ Na kontrolu",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B)),
                  ),
                ),
              ] else if (widget.isParentView || (activeChild?.isParent == true)) ...[
                // In parent view, pending tasks wait for children to fulfill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: (isDuty ? const Color(0xFF059669) : const Color(0xFF64748B)).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isDuty ? const Color(0xFF059669) : const Color(0xFF64748B)).withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    isDuty ? "🧹 Otvorená pre deti" : "⏳ Čaká na dieťa",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isDuty ? const Color(0xFF059669) : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                    ),
                  ),
                ),
              ] else ...[
                // Fulfill Action Button for Child
                Builder(builder: (_) {
                  final childGradient = AppColors.getThemeGradientByIndex(
                    activeChild?.themeIndex,
                    displayName: activeChild?.displayName,
                    avatarUrl: activeChild?.avatarUrl,
                  );
                  final childColor = AppColors.getThemeColorByIndex(
                    activeChild?.themeIndex,
                    displayName: activeChild?.displayName,
                    avatarUrl: activeChild?.avatarUrl,
                  );

                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                      shadowColor: isDuty
                          ? const Color(0xFF059669).withOpacity(0.4)
                          : childColor.withOpacity(0.4),
                    ).copyWith(
                      backgroundColor: WidgetStateProperty.all(Colors.transparent),
                    ),
                    onPressed: activeChild != null
                        ? () => _onFulfillTask(task, activeChild)
                        : null,
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: isDuty
                            ? const LinearGradient(colors: [Color(0xFF059669), Color(0xFF047857)])
                            : childGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Text(
                          isDuty ? "Spravil/a som to! 🚀" : "Mám to! 💪",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTask(BuildContext context, TaskEntity task, String dateStr, TaskProvider taskProvider) {
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    if (task.scheduleType == 'oneTime') {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              "Vymazať úlohu?",
              style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w900),
            ),
            content: Text(
              "Naozaj chcete natrvalo vymazať úlohu \"${task.title}\"?",
              style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF475569)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text("Zrušiť", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade700)),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  taskProvider.deleteTask(task.id).then((_) {
                    _showToast("🗑️ Úloha \"${task.title}\" bola vymazaná");
                  });
                },
                child: const Text("Vymazať", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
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
            backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              "Vymazať opakovanú úlohu?",
              style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w900),
            ),
            content: Text(
              "Naozaj chcete vymazať opakovanú úlohu \"${task.title}\"?\nMôžete ju zrušiť iba na dnešný deň, alebo ju vymazať úplne (pre všetky dni).",
              style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF475569)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text("Zrušiť", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade700)),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  taskProvider.excludeTaskDate(task.id, dateStr).then((_) {
                    _showToast("🗓️ Úloha bola na dnes zrušená");
                  });
                },
                child: const Text("Iba na tento deň", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  taskProvider.deleteTask(task.id).then((_) {
                    _showToast("🗑️ Úloha bola kompletne vymazaná");
                  });
                },
                child: const Text("Vymazať úplne", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      );
    }
  }
}
