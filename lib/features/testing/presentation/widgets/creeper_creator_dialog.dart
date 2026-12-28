import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/creeper_quest_model.dart';
import '../../data/services/gemini_service.dart';
import '../providers/creeper_provider.dart';

class CreeperCreatorDialog extends StatefulWidget {
  final String parentId;
  final String familyId;

  const CreeperCreatorDialog({
    super.key,
    required this.parentId,
    required this.familyId,
  });

  @override
  State<CreeperCreatorDialog> createState() => _CreeperCreatorDialogState();
}

class _CreeperCreatorDialogState extends State<CreeperCreatorDialog> {
  final _titleController = TextEditingController(text: 'Angličtina – nová lekcia');
  final _deadlineController = TextEditingController(text: 'Dnes do 20:00');
  final _rewardController = TextEditingController(text: '50');
  final _penaltyController = TextEditingController(text: '20');

  final _newWordEnController = TextEditingController();
  final _newWordSkController = TextEditingController();
  final _newWordHintController = TextEditingController();

  String _selectedChildId = 'all';
  bool _isScanning = false;
  bool _isSaving = false;
  final List<CreeperWordModel> _words = [];

  @override
  void dispose() {
    _titleController.dispose();
    _deadlineController.dispose();
    _rewardController.dispose();
    _penaltyController.dispose();
    _newWordEnController.dispose();
    _newWordSkController.dispose();
    _newWordHintController.dispose();
    super.dispose();
  }

  void _addManualWord() {
    final en = _newWordEnController.text.trim().toUpperCase();
    final sk = _newWordSkController.text.trim();
    final hint = _newWordHintController.text.trim();
    if (en.isEmpty || sk.isEmpty) return;

    setState(() {
      _words.add(CreeperWordModel(word: en, translation: sk, hint: hint));
      _newWordEnController.clear();
      _newWordSkController.clear();
      _newWordHintController.clear();
    });
  }

  Future<void> _scanWordsFromPhoto(ImageSource source) async {
    setState(() => _isScanning = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, maxWidth: 1400, imageQuality: 85);
      if (picked == null) {
        if (mounted) setState(() => _isScanning = false);
        return;
      }

      final bytes = await picked.readAsBytes();
      final extracted = await GeminiService.extractEnglishWordsFromImage(
        imageBytes: bytes,
        mimeType: 'image/jpeg',
      );

      if (mounted) {
        setState(() {
          _words.addAll(extracted);
          _isScanning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🤖 Gemini našlo ${extracted.length} slovíčok!'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba skenovania: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _saveQuest() async {
    if (_titleController.text.trim().isEmpty || _words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zadajte názov výzvy a aspoň 1 anglické slovíčko.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final reward = int.tryParse(_rewardController.text.trim()) ?? 50;
      final penalty = int.tryParse(_penaltyController.text.trim()) ?? 20;

      final quest = CreeperQuestModel(
        id: '',
        title: _titleController.text.trim(),
        childId: _selectedChildId,
        parentId: widget.parentId,
        familyId: widget.familyId,
        deadline: _deadlineController.text.trim(),
        rewardPoints: reward < 0 ? 0 : reward,
        penaltyPoints: penalty < 0 ? 0 : penalty,
        maxMistakes: 10,
        status: 'pending',
        createdAt: DateTime.now(),
        words: List.from(_words),
      );

      await Provider.of<CreeperProvider>(context, listen: false).createQuest(quest);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba uloženia: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final isSk = context.watch<LanguageProvider>().languageCode == 'sk';
    final authProvider = context.watch<AuthProvider>();
    final parent = authProvider.currentUser;
    final parentColor = AppColors.getThemeColorByIndex(
      parent?.themeIndex,
      displayName: parent?.displayName,
      avatarUrl: parent?.avatarUrl,
    );
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
    final bgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final fieldFill = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade300;

    return AlertDialog(
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
      ),
      title: Row(
        children: [
          const Text('👾 ', style: TextStyle(fontSize: 24)),
          Expanded(
            child: Text(
              isSk ? 'Nová Creeper výzva' : 'New Creeper Quest',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Target child selector
              DropdownButtonFormField<String>(
                value: _selectedChildId,
                dropdownColor: bgColor,
                style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: isSk ? 'Pre koho' : 'Assign to',
                  filled: true,
                  fillColor: fieldFill,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text(isSk ? '👨‍👩‍👧‍👦 Všetky deti' : '👨‍👩‍👧‍👦 All children'),
                  ),
                  ...authProvider.children.map((c) => DropdownMenuItem(
                        value: c.uid,
                        child: Text(c.displayName),
                      )),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedChildId = val);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _titleController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: isSk ? 'Názov lekcie' : 'Lesson title',
                  filled: true,
                  fillColor: fieldFill,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _rewardController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textColor),
                      decoration: InputDecoration(
                        labelText: isSk ? 'Odmena (+b.)' : 'Reward (+pts)',
                        filled: true,
                        fillColor: fieldFill,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _penaltyController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textColor),
                      decoration: InputDecoration(
                        labelText: isSk ? 'Výbuch (-b.)' : 'Boom (-pts)',
                        filled: true,
                        fillColor: fieldFill,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _deadlineController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: isSk ? 'Termín (voliteľné)' : 'Deadline (optional)',
                  filled: true,
                  fillColor: fieldFill,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 14),

              // AI Scan & Preset buttons
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: _isScanning ? null : () => _scanWordsFromPhoto(ImageSource.camera),
                    icon: _isScanning
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.camera_alt_rounded, size: 16),
                    label: Text(isSk ? 'Odfotiť učebnicu (AI)' : 'Scan Textbook (AI)', style: const TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: parentColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isScanning ? null : () => _scanWordsFromPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded, size: 16),
                    label: Text(isSk ? 'Z galérie' : 'Gallery', style: const TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textColor,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _titleController.text = 'Unit 3: This is my nose!';
                        _words
                          ..clear()
                          ..addAll(CreeperQuestModel.defaultUnit3Words);
                      });
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: Text(isSk ? 'Načítať Unit 3' : 'Load Unit 3', style: const TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF10B981),
                      side: const BorderSide(color: Color(0xFF10B981)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Manual add word box
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: fieldFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isSk ? 'Pridať slovíčko ručne:' : 'Add word manually:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: subTextColor),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newWordEnController,
                            style: TextStyle(color: textColor, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'EN (napr. APPLE)',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _newWordSkController,
                            style: TextStyle(color: textColor, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'SK (napr. Jablko)',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newWordHintController,
                            style: TextStyle(color: textColor, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: isSk ? 'Nápoveda (voliteľná)' : 'Hint (optional)',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          onPressed: _addManualWord,
                          style: IconButton.styleFrom(backgroundColor: parentColor),
                          icon: const Icon(Icons.add_rounded, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Words list preview
              Text(
                '${isSk ? 'Slovíčka vo výzve' : 'Words in quest'} (${_words.length}):',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textColor),
              ),
              const SizedBox(height: 6),
              if (_words.isEmpty)
                Text(
                  isSk ? 'Zatiaľ žiadne slovíčka. Naskenuj učebnicu, načítaj Unit 3 alebo pridaj ručne.' : 'No words yet.',
                  style: TextStyle(fontSize: 12, color: subTextColor),
                )
              else
                ..._words.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final w = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: fieldFill,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${w.word} — ${w.translation}',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18, color: Colors.redAccent),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          onPressed: () => setState(() => _words.removeAt(idx)),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: Text(isSk ? 'Zrušiť' : 'Cancel', style: TextStyle(color: subTextColor)),
        ),
        ElevatedButton.icon(
          onPressed: _isSaving ? null : _saveQuest,
          icon: _isSaving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.save_rounded),
          label: Text(isSk ? 'Priradiť deťom' : 'Assign Quest'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ],
    );
  }
}
