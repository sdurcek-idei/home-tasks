import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/utils/task_icon_helper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../tasks/domain/entities/task_entity.dart';
import '../../../tasks/presentation/providers/task_provider.dart';

class CreateTaskScreen extends StatefulWidget {
  final TaskEntity? taskToEdit;
  const CreateTaskScreen({super.key, this.taskToEdit});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _newSubtaskController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String? _selectedChildId;
  List<String> _selectedChildIds = [];
  int _selectedPoints = 20;
  final _pointsController = TextEditingController(text: '20');
  DateTime? _selectedDueDate;
  bool _requiresPhotoProof = false;
  String _selectedScheduleType = 'oneTime';

  bool _isMandatory = true;
  String _selectedTaskType = 'chore'; // 'chore' (Bežná úloha) vs 'duty' (Domáca výpomoc)
  bool _saveAsTemplate = false;
  final List<TextEditingController> _subTaskControllers = [];
  String? _selectedTemplateId;
  final List<int> _selectedDays = [];
  String _selectedPriority = 'medium'; // 'low', 'medium', 'high'
  String _selectedTimeOfDay = 'any'; // 'any', 'morning', 'noon', 'afternoon'
  String _selectedIconKey = 'default';

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.children.isNotEmpty) {
      _selectedChildId = authProvider.children.first.uid;
      _selectedChildIds = [authProvider.children.first.uid];
    }

    if (widget.taskToEdit != null) {
      final task = widget.taskToEdit!;
      _titleController.text = task.title;
      _descController.text = task.description;
      _selectedChildId = task.assignedTo;
      _selectedChildIds = [task.assignedTo];
      _selectedPoints = task.points;
      _pointsController.text = task.points.toString();
      _selectedDueDate = task.dueDate;
      _requiresPhotoProof = task.requiresPhotoProof;
      _selectedScheduleType = task.scheduleType;
      _isMandatory = task.isMandatory;
      _selectedTaskType = task.taskType;
      _selectedPriority = task.priority;
      _selectedTimeOfDay = task.timeOfDay;
      _selectedIconKey = task.iconKey;

      for (var sub in task.subTasks) {
        _subTaskControllers.add(TextEditingController(text: sub.title));
      }
      _selectedDays.addAll(task.scheduleDays);
    }

    final parentId = authProvider.currentUser?.uid;
    final familyId = authProvider.currentUser?.familyId ?? parentId;
    if (familyId != null) {
      Provider.of<TaskProvider>(context, listen: false).subscribeToTemplates(familyId);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _pointsController.dispose();
    _newSubtaskController.dispose();
    for (var ctrl in _subTaskControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _onTemplateSelected(String? templateId) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    if (templateId == null) {
      setState(() {
        _selectedTemplateId = null;
        _titleController.clear();
        _descController.clear();
        _selectedPoints = 20;
        _pointsController.text = '20';
        _requiresPhotoProof = false;
        _isMandatory = true;
        _selectedTaskType = 'chore';

        for (var ctrl in _subTaskControllers) {
          ctrl.dispose();
        }
        _subTaskControllers.clear();
      });
      return;
    }
    final template = taskProvider.templates.firstWhere((t) => t['id'] == templateId);

    setState(() {
      _selectedTemplateId = templateId;
      _titleController.text = template['title'] ?? '';
      _descController.text = template['description'] ?? '';
      _selectedPoints = (template['points'] ?? 20) as int;
      _pointsController.text = _selectedPoints.toString();
      _requiresPhotoProof = (template['requiresPhotoProof'] ?? false) as bool;
      _isMandatory = (template['isMandatory'] ?? true) as bool;
      _selectedTaskType = (template['taskType'] ?? 'chore') as String;

      for (var ctrl in _subTaskControllers) {
        ctrl.dispose();
      }
      _subTaskControllers.clear();
      final subs = template['subTasks'] as List<dynamic>? ?? [];
      for (var sub in subs) {
        _subTaskControllers.add(TextEditingController(text: sub['title'] ?? ''));
      }
    });
  }

  void _applyPreset(String key, String title, String desc, String iconKey, int points, String timeOfDay, bool proof, Color activeColor) {
    setState(() {
      _titleController.text = title;
      _descController.text = desc;
      _selectedIconKey = iconKey;
      _selectedPoints = points;
      _pointsController.text = points.toString();
      _selectedTimeOfDay = timeOfDay;
      _requiresPhotoProof = proof;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("✨ Načítaná šablóna: \"$title\""),
        backgroundColor: activeColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _selectDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDueDate = picked;
      });
    }
  }

  void _addSubtask() {
    final text = _newSubtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subTaskControllers.add(TextEditingController(text: text));
      _newSubtaskController.clear();
    });
  }

  void _submit(String Function(String) t) async {
    final isDuty = _selectedTaskType == 'duty';
    final hasChildSelected = isDuty || (widget.taskToEdit != null ? (_selectedChildId != null) : _selectedChildIds.isNotEmpty);
    if (_formKey.currentState!.validate() && hasChildSelected) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final parentId = authProvider.currentUser?.uid;
      final familyId = authProvider.currentUser?.familyId ?? parentId;

      if (parentId != null && familyId != null) {
        final finalScheduleType = isDuty ? 'everyday' : _selectedScheduleType;
        final finalPriority = isDuty ? 'medium' : _selectedPriority;
        final finalTimeOfDay = isDuty ? 'any' : _selectedTimeOfDay;
        final finalIsMandatory = isDuty ? false : _isMandatory;

        if (widget.taskToEdit != null) {
          final task = widget.taskToEdit!;
          final existingSubtasks = task.subTasks;
          final subTasks = isDuty
              ? <SubTask>[]
              : _subTaskControllers
                  .where((ctrl) => ctrl.text.trim().isNotEmpty)
                  .map((ctrl) {
                    final text = ctrl.text.trim();
                    final matchIdx = existingSubtasks.indexWhere((s) => s.title == text);
                    if (matchIdx != -1) {
                      return existingSubtasks[matchIdx];
                    }
                    return SubTask(id: const Uuid().v4(), title: text, isCompleted: false);
                  })
                  .toList();

          await taskProvider.updateTask(
            taskId: task.id,
            title: _titleController.text.trim(),
            description: _descController.text.trim(),
            points: int.tryParse(_pointsController.text) ?? _selectedPoints,
            childId: isDuty ? 'all' : (_selectedChildId ?? 'all'),
            parentId: parentId,
            familyId: familyId,
            status: task.status,
            dueDate: finalScheduleType == 'oneTime' ? _selectedDueDate : null,
            requiresPhotoProof: _requiresPhotoProof,
            scheduleType: finalScheduleType,
            subTasks: subTasks,
            scheduleDays: finalScheduleType == 'specificDays' ? _selectedDays : const [],
            isMandatory: finalIsMandatory,
            taskType: _selectedTaskType,
            timeOfDay: finalTimeOfDay,
            priority: finalPriority,
            iconKey: _selectedIconKey,
            completedAt: task.completedAt,
            approvedAt: task.approvedAt,
            proofImageUrl: task.proofImageUrl,
            lastCompletedDate: task.lastCompletedDate,
            lastApprovedDate: task.lastApprovedDate,
          );
        } else {
          if (isDuty) {
            await taskProvider.createTask(
              title: _titleController.text.trim(),
              description: _descController.text.trim(),
              points: int.tryParse(_pointsController.text) ?? _selectedPoints,
              childId: 'all',
              parentId: parentId,
              familyId: familyId,
              dueDate: null,
              requiresPhotoProof: _requiresPhotoProof,
              scheduleType: 'everyday',
              subTasks: const [],
              scheduleDays: const [],
              isMandatory: false,
              taskType: 'duty',
              timeOfDay: 'any',
              priority: 'medium',
              iconKey: _selectedIconKey,
              saveAsTemplate: _saveAsTemplate,
            );
          } else {
            final baseSubTasks = _subTaskControllers
                .where((ctrl) => ctrl.text.trim().isNotEmpty)
                .map((ctrl) => SubTask(id: const Uuid().v4(), title: ctrl.text.trim(), isCompleted: false))
                .toList();

            for (final childId in _selectedChildIds) {
              final childSubTasks = baseSubTasks.map((s) => SubTask(id: const Uuid().v4(), title: s.title, isCompleted: false)).toList();

              await taskProvider.createTask(
                title: _titleController.text.trim(),
                description: _descController.text.trim(),
                points: int.tryParse(_pointsController.text) ?? _selectedPoints,
                childId: childId,
                parentId: parentId,
                familyId: familyId,
                dueDate: _selectedScheduleType == 'oneTime' ? _selectedDueDate : null,
                requiresPhotoProof: _requiresPhotoProof,
                scheduleType: _selectedScheduleType,
                subTasks: childSubTasks,
                scheduleDays: _selectedScheduleType == 'specificDays' ? _selectedDays : const [],
                isMandatory: _isMandatory,
                taskType: _selectedTaskType,
                timeOfDay: _selectedTimeOfDay,
                priority: _selectedPriority,
                iconKey: _selectedIconKey,
                saveAsTemplate: _saveAsTemplate,
              );
            }
          }
        }

        if (mounted) {
          if (taskProvider.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(taskProvider.errorMessage!),
                backgroundColor: Colors.redAccent,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(widget.taskToEdit != null ? t('task_updated_success') : t('task_created_success')),
                backgroundColor: const Color(0xFF10B981),
              ),
            );
            Navigator.of(context).pop();
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final t = langProvider.translate;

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

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Navigation Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black.withOpacity(0.4) : Colors.black.withOpacity(0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                "➕ ",
                                style: TextStyle(fontSize: 16),
                              ),
                              Expanded(
                                child: Text(
                                  widget.taskToEdit != null ? "UPRAVIŤ ÚLOHU" : "PRIRADIŤ NOVÚ ÚLOHU",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                                    letterSpacing: 0.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: isDark ? Colors.white.withOpacity(0.25) : Colors.grey.shade300),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.arrow_back, size: 14, color: isDark ? Colors.white : const Color(0xFF1E293B)),
                                const SizedBox(width: 4),
                                Text(
                                  "Späť",
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Main Glassmorphism / Form Card
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.04) : Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black.withOpacity(0.5) : Colors.black.withOpacity(0.05),
                          blurRadius: 40,
                          offset: const Offset(0, 20),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // SECTION 1: Typ Priradenia
                          _buildSectionTitle("📌 TYP PRIRADENIA", isDark: isDark),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => setState(() => _selectedTaskType = 'chore'),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    height: 56,
                                    decoration: BoxDecoration(
                                      gradient: _selectedTaskType == 'chore' ? parentGradient : null,
                                      color: _selectedTaskType == 'chore'
                                          ? null
                                          : (isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _selectedTaskType == 'chore'
                                            ? parentColor
                                            : (isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
                                      ),
                                      boxShadow: _selectedTaskType == 'chore'
                                          ? [
                                              BoxShadow(
                                                color: parentColor.withOpacity(0.4),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Center(
                                      child: Text(
                                        "📑 Bežná úloha (Pre dieťa)",
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: _selectedTaskType == 'chore'
                                              ? Colors.white
                                              : (isDark ? Colors.white.withOpacity(0.8) : const Color(0xFF334155)),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: InkWell(
                                  onTap: () => setState(() => _selectedTaskType = 'duty'),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    height: 56,
                                    decoration: BoxDecoration(
                                      gradient: _selectedTaskType == 'duty'
                                          ? const LinearGradient(
                                              colors: [Color(0xFF059669), Color(0xFF047857)],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            )
                                          : null,
                                      color: _selectedTaskType == 'duty'
                                          ? null
                                          : (isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _selectedTaskType == 'duty'
                                            ? const Color(0xFF059669)
                                            : (isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
                                      ),
                                      boxShadow: _selectedTaskType == 'duty'
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFF059669).withOpacity(0.4),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Center(
                                      child: Text(
                                        "🧹 Domáca výpomoc (Všetci)",
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: _selectedTaskType == 'duty'
                                              ? Colors.white
                                              : (isDark ? Colors.white.withOpacity(0.8) : const Color(0xFF334155)),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Quick Preset 3D Chore Chips
                          _buildSectionTitle("⚡ RÝCHLY VÝBER Z PREDEFINOVANÝCH PRÁC", isDark: isDark),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildPresetChip("bed", "Ustlať posteľ", "Ustlať si posteľ v izbe a upraviť vankúše", "bed", 10, "morning", true, isDark: isDark, activeColor: parentColor),
                                _buildPresetChip("plants", "Poliať kvety", "Poliať kvety v obývačke aj na balkóne", "plants", 10, "morning", true, isDark: isDark, activeColor: parentColor),
                                _buildPresetChip("reading", "Čítať knihu", "Prečítať počet strán podľa dohody", "book", 15, "any", true, isDark: isDark, activeColor: parentColor),
                                _buildPresetChip("trash", "Vyniesť smeti", "Vyniesť vyseparované smeti do zberných nádob", "trash", 10, "any", false, isDark: isDark, activeColor: parentColor),
                                _buildPresetChip("dish", "Umývačka riadu", "Vyložiť a naložiť umývačku riadu", "dishwasher", 15, "any", false, isDark: isDark, activeColor: parentColor),
                                _buildPresetChip("vacuum", "Vysávať izbu", "Povysávať koberce a podlahu v izbe", "vacuum", 20, "afternoon", false, isDark: isDark, activeColor: parentColor),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // SECTION 2: Základné Údaje
                          _buildSectionTitle("🎨 IKONA & NÁZOV ÚLOHY", isDark: isDark),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: isDark ? Colors.white.withOpacity(0.25) : Colors.grey.shade300),
                                ),
                                child: Center(
                                  child: TaskIconHelper.buildModernIconBadge(_selectedIconKey, title: _titleController.text, size: 46, iconSize: 24),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: TaskIconHelper.availableIcons.any((i) => i.key == _selectedIconKey) ? _selectedIconKey : 'default',
                                      dropdownColor: isDark ? const Color(0xFF1E2235) : Colors.white,
                                      isExpanded: true,
                                      style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                                      items: TaskIconHelper.availableIcons.map((item) {
                                        return DropdownMenuItem<String>(
                                          value: item.key,
                                          child: Row(
                                            children: [
                                              Icon(item.iconData, color: item.color, size: 18),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  langProvider.languageCode == 'sk' ? item.labelSk : item.labelEn,
                                                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 13),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) setState(() => _selectedIconKey = val);
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Názov Úlohy
                          _buildInputLabel("NÁZOV ÚLOHY", isDark: isDark),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _titleController,
                            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold),
                            decoration: _buildInputDecoration("Zadajte názov úlohy...", isDark: isDark, activeColor: parentColor),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return t('task_title_required');
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // Detaily / Popis
                          _buildInputLabel("DETAILY / POPIS", isDark: isDark),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _descController,
                            maxLines: 3,
                            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B)),
                            decoration: _buildInputDecoration("Zadajte podrobnosti alebo inštrukcie...", isDark: isDark, activeColor: parentColor),
                          ),
                          const SizedBox(height: 24),

                          // SECTION 3: Priradiť pre (Child Assignee Selector with Profile Colors)
                          if (_selectedTaskType != 'duty') ...[
                            _buildSectionTitle("🧒 PRIRADIŤ PRE", isDark: isDark),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: authProvider.children.map((child) {
                                final isSelected = widget.taskToEdit != null ? (_selectedChildId == child.uid) : _selectedChildIds.contains(child.uid);
                                final avatarPath = TaskIconHelper.get3dImageAsset(null) ?? 'assets/images/3d_slider/${child.displayName.toLowerCase()}_3d.png';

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

                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (widget.taskToEdit != null) {
                                        _selectedChildId = child.uid;
                                      } else {
                                        if (isSelected) {
                                          if (_selectedChildIds.length > 1) {
                                            _selectedChildIds.remove(child.uid);
                                          }
                                        } else {
                                          _selectedChildIds.add(child.uid);
                                        }
                                      }
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      gradient: isSelected ? childGradient : null,
                                      color: isSelected
                                          ? null
                                          : (isDark ? childColor.withOpacity(0.16) : childColor.withOpacity(0.08)),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isSelected ? childColor : (isDark ? childColor.withOpacity(0.35) : childColor.withOpacity(0.25)),
                                        width: isSelected ? 1.8 : 1.0,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: childColor.withOpacity(0.4),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ClipOval(
                                          child: Image.asset(
                                            avatarPath,
                                            width: 28,
                                            height: 28,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => CircleAvatar(
                                              radius: 14,
                                              backgroundColor: childColor,
                                              child: Text(child.displayName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          child.displayName,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: isSelected ? Colors.white : (isDark ? Colors.white : const Color(0xFF1E293B)),
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 4),
                                          const Text("✓", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // SECTION 4: Odmena v Bodoch & Čas Dňa & Priorita
                          _buildSectionTitle("⭐ ODMENA V BODOCH", isDark: isDark),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              ...[10, 20, 50, 100].map((pts) {
                                final isSelected = _selectedPoints == pts;
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 6.0),
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          _selectedPoints = pts;
                                          _pointsController.text = pts.toString();
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        height: 44,
                                        decoration: BoxDecoration(
                                          gradient: isSelected ? parentGradient : null,
                                          color: isSelected ? null : (isDark ? Colors.white.withOpacity(0.07) : Colors.grey.shade100),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isSelected ? parentColor : (isDark ? Colors.white.withOpacity(0.16) : Colors.grey.shade300),
                                          ),
                                          boxShadow: isSelected
                                              ? [
                                                  BoxShadow(
                                                    color: parentColor.withOpacity(0.4),
                                                    blurRadius: 12,
                                                    offset: const Offset(0, 4),
                                                  ),
                                                ]
                                              : [],
                                        ),
                                        child: Center(
                                          child: Text(
                                            "+$pts 🌟",
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : (isDark ? Colors.white : const Color(0xFF1E293B)),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _pointsController,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                                  decoration: _buildInputDecoration("Vlastné body...", isDark: isDark, activeColor: parentColor),
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedPoints = int.tryParse(val) ?? 0;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Čas Dňa & Priorita Pills
                          if (_selectedTaskType != 'duty') ...[
                            _buildSectionTitle("⏰ ČAS DŇA & PRIORITA", isDark: isDark),
                            const SizedBox(height: 12),

                            // Čas Dňa
                            _buildInputLabel("ČAS DŇA", isDark: isDark),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildPill("⏰ Kedykoľvek", 'any', _selectedTimeOfDay, (val) => setState(() => _selectedTimeOfDay = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                                _buildPill("🌅 Doobeda", 'morning', _selectedTimeOfDay, (val) => setState(() => _selectedTimeOfDay = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                                _buildPill("☀️ Na obed", 'noon', _selectedTimeOfDay, (val) => setState(() => _selectedTimeOfDay = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                                _buildPill("🌆 Poobede", 'afternoon', _selectedTimeOfDay, (val) => setState(() => _selectedTimeOfDay = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Priorita
                            _buildInputLabel("PRIORITA", isDark: isDark),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildPill("🟢 Nízka", 'low', _selectedPriority, (val) => setState(() => _selectedPriority = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                                _buildPill("🟡 Stredná", 'medium', _selectedPriority, (val) => setState(() => _selectedPriority = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                                _buildPill("🔴 Vysoká", 'high', _selectedPriority, (val) => setState(() => _selectedPriority = val), isDark: isDark, activeGradient: parentGradient, activeColor: parentColor),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Typ Opakovania
                            _buildInputLabel("TYP OPAKOVANIA", isDark: isDark),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedScheduleType,
                                  dropdownColor: isDark ? const Color(0xFF1E2235) : Colors.white,
                                  isExpanded: true,
                                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                                  items: [
                                    DropdownMenuItem(value: 'oneTime', child: Text(t('one_time_task'))),
                                    DropdownMenuItem(value: 'schoolDay', child: Text(t('school_day_task'))),
                                    DropdownMenuItem(value: 'vacation', child: Text(t('vacation_task'))),
                                    DropdownMenuItem(value: 'everyday', child: Text(t('everyday_task'))),
                                    DropdownMenuItem(value: 'specificDays', child: Text(t('specific_days_task') != 'specific_days_task' ? t('specific_days_task') : 'Konkrétne dni v týždni')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedScheduleType = val);
                                  },
                                ),
                              ),
                            ),
                            if (_selectedScheduleType == 'specificDays') ...[
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: List.generate(7, (i) {
                                    final dayNum = i + 1;
                                    final dayLabels = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];
                                    final isSelected = _selectedDays.contains(dayNum);
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6.0),
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            if (isSelected) {
                                              _selectedDays.remove(dayNum);
                                            } else {
                                              _selectedDays.add(dayNum);
                                            }
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(16),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            gradient: isSelected ? parentGradient : null,
                                            color: isSelected ? null : (isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100),
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(
                                              color: isSelected ? parentColor : (isDark ? Colors.white24 : Colors.grey.shade300),
                                            ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: parentColor.withOpacity(0.35),
                                                      blurRadius: 8,
                                                      offset: const Offset(0, 3),
                                                    ),
                                                  ]
                                                : [],
                                          ),
                                          child: Text(
                                            dayLabels[i],
                                            style: TextStyle(
                                              color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                            if (_selectedScheduleType == 'oneTime') ...[
                              const SizedBox(height: 12),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text("Termín splnenia (Voliteľné)", style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13)),
                                subtitle: Text(
                                  _selectedDueDate == null
                                      ? "Bez termínu"
                                      : "${_selectedDueDate!.day}/${_selectedDueDate!.month}/${_selectedDueDate!.year}",
                                  style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 12),
                                ),
                                trailing: TextButton.icon(
                                  onPressed: _selectDueDate,
                                  icon: Icon(Icons.calendar_month_outlined, color: parentColor, size: 18),
                                  label: Text("Vybrať", style: TextStyle(color: parentColor, fontWeight: FontWeight.bold, fontSize: 13)),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                          ],

                          // SECTION 5: Switches / Toggles Stack
                          _buildSectionTitle("⚙️ VOLITEĽNÉ NASTAVENIA", isDark: isDark),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withOpacity(0.03) : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade200),
                            ),
                            child: Column(
                              children: [
                                _buildToggleRow(
                                  icon: "📷",
                                  title: "Vyžaduje fotku ako dôkaz",
                                  value: _requiresPhotoProof,
                                  onChanged: (val) => setState(() => _requiresPhotoProof = val),
                                  isDark: isDark,
                                  activeColor: parentColor,
                                ),
                                if (_selectedTaskType != 'duty') ...[
                                  Divider(color: isDark ? Colors.white10 : Colors.grey.shade300, height: 16),
                                  _buildToggleRow(
                                    icon: "⚠️",
                                    title: "Povinná úloha (Zobrazí upozornenie)",
                                    value: _isMandatory,
                                    onChanged: (val) => setState(() => _isMandatory = val),
                                    isDark: isDark,
                                    activeColor: parentColor,
                                  ),
                                ],
                                Divider(color: isDark ? Colors.white10 : Colors.grey.shade300, height: 16),
                                _buildToggleRow(
                                  icon: "💾",
                                  title: "Uložiť ako šablónu (pre opakované použitie)",
                                  value: _saveAsTemplate,
                                  onChanged: (val) => setState(() => _saveAsTemplate = val),
                                  isDark: isDark,
                                  activeColor: parentColor,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // SECTION 6: Podúlohy (Checklist)
                          if (_selectedTaskType == 'chore') ...[
                            _buildSectionTitle("📋 PODÚLOHY (CHECKLIST)", isDark: isDark),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withOpacity(0.03) : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade200),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: _newSubtaskController,
                                          style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 13),
                                          decoration: _buildInputDecoration("Zadajte podúlohu...", isDark: isDark, activeColor: parentColor),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: _addSubtask,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: parentColor,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        ),
                                        child: const Text("+ Pridať", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                  if (_subTaskControllers.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    ...List.generate(_subTaskControllers.length, (idx) {
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                "• ${_subTaskControllers[idx].text}",
                                                style: TextStyle(
                                                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                              onPressed: () {
                                                setState(() {
                                                  final ctrl = _subTaskControllers.removeAt(idx);
                                                  ctrl.dispose();
                                                });
                                              },
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // Submit Action Button
                          taskProvider.isLoading
                              ? Center(child: CircularProgressIndicator(color: parentColor))
                              : InkWell(
                                  onTap: () => _submit(t),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    height: 56,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    decoration: BoxDecoration(
                                      gradient: parentGradient,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: parentColor.withOpacity(0.4),
                                          blurRadius: 25,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text("🚀 ", style: TextStyle(fontSize: 18)),
                                        Flexible(
                                          child: Text(
                                            widget.taskToEdit != null ? "ULOŽIŤ ZMENY ÚLOHY" : "PRIRADIŤ ÚLOHU DO APLIKÁCIE",
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                              letterSpacing: 0.5,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ],
                      ),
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

  Widget _buildSectionTitle(String title, {required bool isDark}) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.8,
        color: isDark ? Colors.white70 : const Color(0xFF475569),
      ),
    );
  }

  Widget _buildInputLabel(String label, {required bool isDark}) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: isDark ? Colors.white60 : const Color(0xFF64748B),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint, {required bool isDark, required Color activeColor}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: isDark ? Colors.white.withOpacity(0.4) : Colors.grey.shade500, fontSize: 14),
      filled: true,
      fillColor: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: activeColor, width: 1.5),
      ),
    );
  }

  Widget _buildPresetChip(
    String key,
    String title,
    String desc,
    String iconKey,
    int points,
    String timeOfDay,
    bool proof, {
    required bool isDark,
    required Color activeColor,
  }) {
    final imageAsset = TaskIconHelper.get3dImageAsset(iconKey) ?? 'assets/images/3d_slider/icon_bed_3d.jpg';

    return Padding(
      padding: const EdgeInsets.only(right: 12.0),
      child: InkWell(
        onTap: () => _applyPreset(key, title, desc, iconKey, points, timeOfDay, proof, activeColor),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.07) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  imageAsset,
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.star, color: Colors.amber, size: 24),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E293B)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPill(
    String label,
    String value,
    String currentSelected,
    Function(String) onSelect, {
    required bool isDark,
    required Gradient activeGradient,
    required Color activeColor,
  }) {
    final isSelected = currentSelected == value;
    return InkWell(
      onTap: () => onSelect(value),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected ? activeGradient : null,
          color: isSelected
              ? null
              : (isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? activeColor
                : (isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade300),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : const Color(0xFF334155)),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleRow({
    required String icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
    required Color activeColor,
  }) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.w800, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Switch(
          value: value,
          activeColor: activeColor,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
