import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/textbook_provider.dart';
import '../providers/test_provider.dart';
import '../../data/models/test_model.dart';
import '../../data/models/textbook_model.dart';
import '../../data/services/gemini_service.dart';
import 'test_preview_dialog.dart';

class TestCreatorDialog extends StatefulWidget {
  final String parentId;
  final String familyId;

  const TestCreatorDialog({
    super.key,
    required this.parentId,
    required this.familyId,
  });

  @override
  State<TestCreatorDialog> createState() => _TestCreatorDialogState();
}

class _TestCreatorDialogState extends State<TestCreatorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _promptController = TextEditingController();
  final _customConceptsController = TextEditingController();
  final _dialogScrollController = ScrollController();

  Set<String> _selectedChildIds = {};
  bool _showChildError = false;
  String? _selectedTextbookId;
  String _selectedSubject = 'Matematika';

  // Mode: 'textbook', 'prompt', 'curriculum', 'transcription'
  String _mode = 'prompt';

  // Curriculum options
  int _selectedGrade = 3;
  int _selectedQuarter = 1;
  int _questionCount = 5;

  // Textbook scope options
  int? _upToPageNumber;
  String? _selectedChapter;
  bool _useSpecificChapter = false;

  // Direct scan mode
  bool _isQuickScan = false;
  File? _scannedImageFile;
  bool _isScanning = false;
  String _quickScanConcepts = '';
  bool _isGenerating = false;

  final List<String> _subjects = [
    'Matematika',
    'Slovenský jazyk',
    'Anglický jazyk',
    'Prvouka',
    'Vlastiveda',
    'Informatika',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TextbookProvider>(context, listen: false).loadTextbooks(widget.familyId);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _promptController.dispose();
    _customConceptsController.dispose();
    _dialogScrollController.dispose();
    super.dispose();
  }

  Future<void> _pickPageImage(ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        _scannedImageFile = File(image.path);
        _isScanning = true;
      });

      try {
        final bytes = await _scannedImageFile!.readAsBytes();
        final mimeType = image.mimeType ?? 'image/jpeg';

        final concepts = await GeminiService.extractConceptsFromImage(
          subject: _selectedSubject,
          pageNumber: 999,
          imageBytes: bytes,
          mimeType: mimeType,
        );

        setState(() {
          _quickScanConcepts = concepts;
          _customConceptsController.text = concepts;
          _isScanning = false;
        });
      } catch (e) {
        setState(() {
          _isScanning = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Chyba skenovania: $e'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  Future<void> _handleGenerateTest() async {
    final isValid = _formKey.currentState!.validate();
    if (_selectedChildIds.isEmpty) {
      setState(() {
        _showChildError = true;
      });
      if (_dialogScrollController.hasClients) {
        _dialogScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      if (mounted) {
        final langProvider = Provider.of<LanguageProvider>(context, listen: false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(langProvider.languageCode == 'sk' ? 'Vyberte dieťa pre test' : 'Select a child for the test'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    if (!isValid) return;

    setState(() {
      _isGenerating = true;
    });

    try {
      List<TestQuestionModel> generatedQuestions = [];
      String? transcriptionText;
      bool isTranscription = false;

      if (_mode == 'prompt') {
        final promptText = _promptController.text.trim();
        generatedQuestions = await GeminiService.generateTestFromPrompt(
          subject: _selectedSubject,
          promptText: promptText.isEmpty ? 'Všeobecné opakovanie' : promptText,
          count: _questionCount,
        );
      } else if (_mode == 'curriculum') {
        generatedQuestions = await GeminiService.generateTestFromCurriculum(
          subject: _selectedSubject,
          grade: _selectedGrade,
          quarter: _selectedQuarter,
          count: _questionCount,
        );
      } else if (_mode == 'transcription') {
        isTranscription = true;
        final topicText = _promptController.text.trim();
        transcriptionText = await GeminiService.generateTranscriptionText(
          subject: _selectedSubject,
          topic: topicText.isEmpty ? 'Rozprávky a zvieratá' : topicText,
          grade: _selectedGrade,
        );
      } else {
        // Textbook / OCR Scan
        final textbookProvider = Provider.of<TextbookProvider>(context, listen: false);
        List<TextbookPageModel> scope = [];
        if (!_isQuickScan && _selectedTextbookId != null) {
          if (_useSpecificChapter && _selectedChapter != null) {
            scope = textbookProvider.activePages.where((p) => p.chapter == _selectedChapter).toList();
          } else if (_upToPageNumber != null) {
            scope = textbookProvider.activePages.where((p) => p.pageNumber <= _upToPageNumber!).toList();
          }
        }
        String materials = _isQuickScan ? _customConceptsController.text : '';
        if (scope.isNotEmpty) {
          materials += "\n" + scope.map((p) => "Strana ${p.pageNumber} (${p.chapter}): ${p.concepts}").join("\n");
        }
        if (materials.trim().isEmpty) materials = "Všeobecná látka pre $_selectedSubject";

        generatedQuestions = await GeminiService.generateTest(
          subject: _selectedSubject,
          materialsText: materials,
          errorHistory: '',
          count: _questionCount,
        );
      }

      setState(() {
        _isGenerating = false;
      });

      if (mounted) {
        Navigator.of(context).pop(); // Close creator dialog

        // Open preview dialog
        showDialog(
          context: context,
          builder: (_) => TestPreviewDialog(
            parentId: widget.parentId,
            familyId: widget.familyId,
            childIds: _selectedChildIds.toList(),
            subject: _selectedSubject,
            title: _titleController.text.trim().isEmpty 
                ? (_mode == 'transcription' ? 'Diktát / Prepisové cvičenie' : 'Test: $_selectedSubject') 
                : _titleController.text.trim(),
            initialQuestions: generatedQuestions,
            isTranscription: isTranscription,
            transcriptionText: transcriptionText,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isGenerating = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba pri generovaní: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final textbookProvider = Provider.of<TextbookProvider>(context);
    final langProvider = Provider.of<LanguageProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final parentColor = AppColors.getThemeColorByIndex(authProvider.currentUser?.themeIndex ?? 0);

    final children = authProvider.children;
    if (_selectedChildIds.isEmpty && !_showChildError && children.isNotEmpty) {
      _selectedChildIds = children.map((c) => c.uid).toSet();
    }

    return AlertDialog(
      scrollable: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(Icons.school_rounded, color: parentColor, size: 28),
          const SizedBox(width: 8),
          Text(
            langProvider.languageCode == 'sk' ? 'Generátor testov' : 'AI Test Generator',
            style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          controller: _dialogScrollController,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Child Selection Chips (Side-by-Side)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    langProvider.languageCode == 'sk' ? 'Priradiť pre dieťa / deti:' : 'Assign to child / children:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (children.length > 1)
                        FilterChip(
                          avatar: CircleAvatar(
                            backgroundColor: Colors.transparent,
                            child: Icon(
                              Icons.people_rounded,
                              size: 16,
                              color: _selectedChildIds.length == children.length ? parentColor : Colors.grey,
                            ),
                          ),
                          label: Text(
                            langProvider.languageCode == 'sk' ? '👥 Všetky deti' : '👥 All children',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _selectedChildIds.length == children.length ? parentColor : (isDark ? Colors.white : AppColors.textDark),
                            ),
                          ),
                          selected: _selectedChildIds.length == children.length && children.isNotEmpty,
                          selectedColor: parentColor.withOpacity(0.18),
                          checkmarkColor: parentColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onSelected: (selected) {
                            setState(() {
                              _showChildError = false;
                              if (selected) {
                                _selectedChildIds = children.map((c) => c.uid).toSet();
                              } else {
                                _selectedChildIds.clear();
                              }
                            });
                          },
                        ),
                      ...children.map((c) {
                        final isSelected = _selectedChildIds.contains(c.uid);
                        final childColor = AppColors.getThemeColorByIndex(c.themeIndex);
                        return FilterChip(
                          avatar: CircleAvatar(
                            backgroundColor: isSelected ? childColor : Colors.grey.shade400,
                            child: Text(
                              c.displayName.isNotEmpty ? c.displayName[0].toUpperCase() : '👦',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                          label: Text(
                            c.displayName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? childColor : (isDark ? Colors.white : AppColors.textDark),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: childColor.withOpacity(0.18),
                          checkmarkColor: childColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onSelected: (selected) {
                            setState(() {
                              _showChildError = false;
                              if (selected) {
                                _selectedChildIds.add(c.uid);
                              } else {
                                _selectedChildIds.remove(c.uid);
                              }
                            });
                          },
                        );
                      }),
                    ],
                  ),
                  if (_showChildError && _selectedChildIds.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        langProvider.languageCode == 'sk' ? 'Vyberte aspoň jedno dieťa' : 'Select at least one child',
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Subject Dropdown
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _selectedSubject,
                dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                decoration: InputDecoration(
                  labelText: langProvider.languageCode == 'sk' ? 'Predmet' : 'Subject',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: _subjects.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedSubject = val!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // 3. Generator Mode Tabs/Options
              Text("Typ a zdroj testu:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text("Téma / Popis"),
                    selected: _mode == 'prompt',
                    onSelected: (selected) {
                      if (selected) setState(() => _mode = 'prompt');
                    },
                    selectedColor: parentColor.withOpacity(0.25),
                  ),
                  ChoiceChip(
                    label: const Text("Školské osnovy"),
                    selected: _mode == 'curriculum',
                    onSelected: (selected) {
                      if (selected) setState(() => _mode = 'curriculum');
                    },
                    selectedColor: parentColor.withOpacity(0.25),
                  ),
                  ChoiceChip(
                    label: const Text("Prepísanie na papier 📝"),
                    selected: _mode == 'transcription',
                    onSelected: (selected) {
                      if (selected) setState(() => _mode = 'transcription');
                    },
                    selectedColor: parentColor.withOpacity(0.25),
                  ),
                  ChoiceChip(
                    label: const Text("Učebnica / Scan 📚"),
                    selected: _mode == 'textbook',
                    onSelected: (selected) {
                      if (selected) setState(() => _mode = 'textbook');
                    },
                    selectedColor: parentColor.withOpacity(0.25),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Mode Specific Inputs
              if (_mode == 'prompt' || _mode == 'transcription') ...[
                TextFormField(
                  controller: _promptController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: _mode == 'transcription' ? "Téma diktátu (napr. Rozprávky, Vybrané slová)" : "Téma / Popis učiva",
                    hintText: "napr. Vybrané slová po B, násobilka 7 a 8, Rozprávky...",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],

              if (_mode == 'curriculum' || _mode == 'transcription') ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Ročník ZŠ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textLight)),
                          const SizedBox(height: 4),
                          DropdownButtonFormField<int>(
                            value: _selectedGrade,
                            isExpanded: true,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: List.generate(9, (i) => i + 1).map((g) {
                              return DropdownMenuItem(value: g, child: Text("$g. ročník"));
                            }).toList(),
                            onChanged: (val) => setState(() => _selectedGrade = val!),
                          ),
                        ],
                      ),
                    ),
                    if (_mode == 'curriculum') ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Štvrťrok", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textLight)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<int>(
                              value: _selectedQuarter,
                              isExpanded: true,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: [1, 2, 3, 4].map((q) {
                                return DropdownMenuItem(value: q, child: Text("$q. štvrťrok"));
                              }).toList(),
                              onChanged: (val) => setState(() => _selectedQuarter = val!),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],


              if (_mode != 'transcription') ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _questionCount,
                  decoration: InputDecoration(
                    labelText: "Počet príkladov / otázok",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: [4, 5, 8, 10, 12, 15].map((cnt) {
                    return DropdownMenuItem(value: cnt, child: Text("$cnt príkladov"));
                  }).toList(),
                  onChanged: (val) => setState(() => _questionCount = val!),
                ),
              ],

              if (_mode == 'textbook') ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('Učebnica', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        value: false,
                        groupValue: _isQuickScan,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setState(() => _isQuickScan = val!),
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('Odfotiť', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        value: true,
                        groupValue: _isQuickScan,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setState(() => _isQuickScan = val!),
                      ),
                    ),
                  ],
                ),
                if (!_isQuickScan) ...[
                  DropdownButtonFormField<String>(
                    value: _selectedTextbookId,
                    decoration: InputDecoration(
                      labelText: 'Vybrať učebnicu',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: textbookProvider.textbooks.map((tb) {
                      return DropdownMenuItem(value: tb.id, child: Text("${tb.title} (${tb.subject})"));
                    }).toList(),
                    onChanged: (val) async {
                      setState(() => _selectedTextbookId = val);
                      if (val != null) {
                        await textbookProvider.loadPages(widget.familyId, val);
                        setState(() {});
                      }
                    },
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPageImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text("Kamera"),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPageImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded, size: 18),
                          label: const Text("Galéria"),
                        ),
                      ),
                    ],
                  ),
                  if (_quickScanConcepts.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _customConceptsController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Načítané témy z foto',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ],
              ],

              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Názov testu (Nepovinné)',
                  hintText: 'napr. Prázdninové cvičenie',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zrušiť', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
        ),
        ElevatedButton.icon(
          onPressed: (_isGenerating || _isScanning) ? null : _handleGenerateTest,
          icon: _isGenerating
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
          label: Text(
            _isGenerating ? "Generujem AI test..." : "Generovať & Náhľad 📝",
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: parentColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }
}
