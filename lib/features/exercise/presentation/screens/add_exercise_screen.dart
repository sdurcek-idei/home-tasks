import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/exercise_entity.dart';
import '../providers/exercise_provider.dart';

class AddExerciseScreen extends StatefulWidget {
  final String familyId;
  final ExerciseEntity? exerciseToEdit;

  const AddExerciseScreen({
    super.key,
    required this.familyId,
    this.exerciseToEdit,
  });

  @override
  State<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends State<AddExerciseScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _videoUrlController;
  late TextEditingController _pointsController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.exerciseToEdit?.title ?? '');
    _descriptionController = TextEditingController(text: widget.exerciseToEdit?.description ?? '');
    _videoUrlController = TextEditingController(text: widget.exerciseToEdit?.videoUrl ?? '');
    _pointsController = TextEditingController(text: widget.exerciseToEdit?.points.toString() ?? '10');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _videoUrlController.dispose();
    _pointsController.dispose();
    super.dispose();
  }

  void _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    
    final exerciseProvider = Provider.of<ExerciseProvider>(context, listen: false);
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final videoUrlVal = _videoUrlController.text.trim();
    final videoUrl = videoUrlVal.isEmpty ? null : videoUrlVal;
    final points = int.tryParse(_pointsController.text) ?? 10;

    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isSk = langProvider.languageCode == 'sk';

    try {
      if (widget.exerciseToEdit != null) {
        final updated = widget.exerciseToEdit!.copyWith(
          title: title,
          description: description,
          videoUrl: videoUrl,
          points: points,
        );
        await exerciseProvider.updateExercise(updated);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isSk ? 'Cvičenie bolo úspešne upravené!' : 'Exercise updated successfully!')),
          );
        }
      } else {
        await exerciseProvider.createExercise(
          familyId: widget.familyId,
          title: title,
          description: description,
          videoUrl: videoUrl,
          points: points,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isSk ? 'Cvičenie bolo úspešne pridané!' : 'Exercise created successfully!')),
          );
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSk = Provider.of<LanguageProvider>(context).languageCode == 'sk';
    
    final t = (String key) {
      if (key == 'exercise_add_title') return isSk ? 'Pridať cvičenie' : 'Add Exercise';
      if (key == 'exercise_edit_title') return isSk ? 'Upraviť cvičenie' : 'Edit Exercise';
      if (key == 'exercise_title_label') return isSk ? 'Názov cvičenia' : 'Exercise Title';
      if (key == 'exercise_desc_label') return isSk ? 'Návod / Popis cvičenia' : 'Instructions / Description';
      if (key == 'exercise_video_label') return isSk ? 'Odkaz na video (napr. YouTube URL)' : 'Video Link (e.g. YouTube URL)';
      if (key == 'exercise_points_label') return isSk ? 'Body za odcvičenie' : 'Points for completion';
      if (key == 'exercise_btn_save') return isSk ? 'Uložiť cvičenie' : 'Save Exercise';
      return key;
    };

    final isEdit = widget.exerciseToEdit != null;
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final authProvider = Provider.of<AuthProvider>(context);
    final parentThemeIndex = authProvider.currentUser?.themeIndex ?? 0;
    final parentColor = AppColors.getThemeColorByIndex(parentThemeIndex);
    final parentGradient = AppColors.getThemeGradientByIndex(parentThemeIndex);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          isEdit ? t('exercise_edit_title') : t('exercise_add_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: parentGradient),
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 0,
                  color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('exercise_title_label'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _titleController,
                          style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                          decoration: InputDecoration(
                            hintText: isSk ? 'napr. Ranná rozcvička' : 'e.g. Morning Stretch',
                            hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade200),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: parentColor, width: 1.5),
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return isSk ? 'Prosím zadajte názov' : 'Please enter a title';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        
                        Text(
                          t('exercise_desc_label'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 5,
                          style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                          decoration: InputDecoration(
                            hintText: isSk 
                                ? 'Zadajte pokyny a zoznam cvikov...' 
                                : 'Enter instructions and list of movements...',
                            hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade200),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: parentColor, width: 1.5),
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return isSk ? 'Prosím zadajte popis' : 'Please enter a description';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        Text(
                          t('exercise_video_label'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _videoUrlController,
                          style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                          decoration: InputDecoration(
                            hintText: 'https://www.youtube.com/watch?...',
                            hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade200),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: parentColor, width: 1.5),
                            ),
                          ),
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty) {
                              final uri = Uri.tryParse(val.trim());
                              if (uri == null || !uri.hasScheme) {
                                return isSk ? 'Prosím zadajte platný odkaz' : 'Please enter a valid link';
                              }
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        Text(
                          t('exercise_points_label'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _pointsController,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade200),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: parentColor, width: 1.5),
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return isSk ? 'Zadajte body' : 'Please enter points';
                            }
                            final numVal = int.tryParse(val);
                            if (numVal == null || numVal <= 0) {
                              return isSk ? 'Body musia byť kladné číslo' : 'Points must be positive';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: parentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          t('exercise_btn_save'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
