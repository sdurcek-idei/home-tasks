import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/test_model.dart';
import '../../data/services/gemini_service.dart';
import '../providers/test_provider.dart';

class TestPreviewDialog extends StatefulWidget {
  final String parentId;
  final String familyId;
  final String? childId;
  final List<String>? childIds;
  final String subject;
  final String title;
  final List<TestQuestionModel> initialQuestions;
  final bool isTranscription;
  final String? transcriptionText;

  const TestPreviewDialog({
    super.key,
    required this.parentId,
    required this.familyId,
    this.childId,
    this.childIds,
    required this.subject,
    required this.title,
    required this.initialQuestions,
    this.isTranscription = false,
    this.transcriptionText,
  });

  @override
  State<TestPreviewDialog> createState() => _TestPreviewDialogState();
}

class _TestPreviewDialogState extends State<TestPreviewDialog> {
  late List<TestQuestionModel> _questions;
  late TextEditingController _rewardPointsController;
  final Map<String, bool> _replacingQuestions = {};
  bool _isAssigning = false;

  List<String> get _targetChildIds {
    if (widget.childIds != null && widget.childIds!.isNotEmpty) {
      return widget.childIds!;
    }
    if (widget.childId != null && widget.childId!.isNotEmpty) {
      return [widget.childId!];
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _questions = List.from(widget.initialQuestions);
    _rewardPointsController = TextEditingController(text: '50');
  }

  @override
  void dispose() {
    _rewardPointsController.dispose();
    super.dispose();
  }

  Future<void> _replaceQuestion(int index) async {
    final q = _questions[index];
    setState(() {
      _replacingQuestions[q.id] = true;
    });

    try {
      final newQuestion = await GeminiService.replaceSingleQuestion(
        subject: widget.subject,
        questionToReplace: q,
        existingQuestions: _questions,
      );

      setState(() {
        _questions[index] = newQuestion;
        _replacingQuestions.remove(q.id);
      });
    } catch (e) {
      setState(() {
        _replacingQuestions.remove(q.id);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba pri výmene otázky: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _assignTest({bool isPrintMode = false}) async {
    setState(() {
      _isAssigning = true;
    });

    try {
      final testProvider = Provider.of<TestProvider>(context, listen: false);
      final points = int.tryParse(_rewardPointsController.text) ?? 50;
      final targetIds = _targetChildIds;

      TestModel? createdTestForPrint;

      for (final cId in targetIds) {
        final newTest = TestModel(
          id: const Uuid().v4(),
          title: widget.title.isEmpty ? "Test: ${widget.subject}" : widget.title,
          subject: widget.subject,
          childId: cId,
          parentId: widget.parentId,
          status: 'pending',
          createdAt: DateTime.now(),
          questions: _questions,
          isTranscription: widget.isTranscription,
          transcriptionText: widget.transcriptionText,
          rewardPoints: points,
        );
        createdTestForPrint = newTest;

        await testProvider.assignDirectTest(
          familyId: widget.familyId,
          test: newTest,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true); // Close preview
        if (isPrintMode && createdTestForPrint != null) {
          _showPrintPreviewModal(createdTestForPrint);
        } else {
          final countText = targetIds.length > 1 ? ' pre ${targetIds.length} deti' : '';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Test bol skontrolovaný a odoslaný$countText! 🚀'),
              backgroundColor: AppColors.approved,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAssigning = false;
        });
      }
    }
  }

  void _showPrintPreviewModal(TestModel test) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final parentColor = AppColors.getThemeColorByIndex(
      authProvider.currentUser?.themeIndex,
      displayName: authProvider.currentUser?.displayName,
      avatarUrl: authProvider.currentUser?.avatarUrl,
    );
    final textColor = isDark ? Colors.white : AppColors.textDark;
    final subTextColor = isDark ? Colors.white70 : Colors.grey.shade700;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
        ),
        title: Row(
          children: [
            Icon(Icons.print_rounded, color: parentColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "Tlačový náhľad testu 🖨️",
                style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: DefaultTextStyle(
              style: TextStyle(color: textColor, fontSize: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.amber.withOpacity(0.15) : Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? Colors.amber.withOpacity(0.4) : Colors.amber.shade200),
                    ),
                    child: Text(
                      "Pripravené na tlač. Môžete vytlačiť tento test na papier pre dieťa.",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.amber.shade300 : Colors.amber.shade900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      test.title.toUpperCase(),
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: textColor),
                    ),
                  ),
                  Text("Meno dieťaťa: ____________________", style: TextStyle(color: subTextColor)),
                  Text("Dátum: ${DateTime.now().day}.${DateTime.now().month}.${DateTime.now().year}", style: TextStyle(color: subTextColor)),
                  const Divider(height: 24),
                  if (test.isTranscription && test.transcriptionText != null) ...[
                    Text("PREPÍŠ NASLEDUJÚCI TEXT RUKOU NA PAPIER:", style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
                        border: Border.all(color: isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        test.transcriptionText!,
                        style: TextStyle(fontSize: 16, height: 1.6, fontFamily: 'monospace', color: textColor),
                      ),
                    ),
                  ] else ...[
                    ...test.questions.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final q = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("$idx. ${q.question}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
                            const SizedBox(height: 6),
                            if (q.type == 'multiple_choice' && q.options != null)
                              ...q.options!.map((opt) => Padding(
                                    padding: const EdgeInsets.only(left: 12, bottom: 4),
                                    child: Text("□  $opt", style: TextStyle(color: textColor)),
                                  ))
                            else if (q.type == 'matching' && q.pairs != null)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: q.pairs!.keys.map((k) => Text("• $k", style: TextStyle(color: textColor))).toList(),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: q.pairs!.values.map((v) => Text("• $v", style: TextStyle(color: textColor))).toList(),
                                    ),
                                  ),
                                ],
                              )
                            else
                              const Text("Odpoveď: __________________________________", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Zavrieť", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Odoslané do tlačiarne! 🖨️"), backgroundColor: AppColors.approved),
              );
            },
            icon: const Icon(Icons.print, color: Colors.white, size: 18),
            label: const Text("Tlačiť", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(backgroundColor: parentColor),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final parentColor = AppColors.getThemeColorByIndex(authProvider.currentUser?.themeIndex ?? 0);
    final targetNames = authProvider.children
        .where((c) => _targetChildIds.contains(c.uid))
        .map((c) => c.displayName)
        .join(', ');

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.preview_rounded, color: parentColor, size: 26),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Náhľad testu",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                      ),
                      if (targetNames.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: parentColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "Pre: $targetNames",
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: parentColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      Text(
                        widget.title.isEmpty ? widget.subject : widget.title,
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : AppColors.textDark),
                ),
              ],
            ),
            Divider(color: isDark ? Colors.white12 : Colors.grey.shade200),
            const SizedBox(height: 4),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _rewardPointsController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                    decoration: InputDecoration(
                      labelText: "Odmena za 100% test (Body ⭐)",
                      labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade700),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (widget.isTranscription && widget.transcriptionText != null) ...[
              Text("Diktát / Prepisový text pre rukopis:", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? Colors.white24 : Colors.grey.shade300),
                ),
                child: Text(
                  widget.transcriptionText!,
                  style: TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w500, color: isDark ? Colors.white : AppColors.textDark),
                ),
              ),
            ] else ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Vygenerované otázky (${_questions.length}):",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : AppColors.textDark),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "💡 Klikni na 🔄 pri otázke pre jej výmenu",
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : AppColors.textLight, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Scrollbar(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _questions.length,
                    itemBuilder: (context, idx) {
                      final q = _questions[idx];
                      final isReplacing = _replacingQuestions[q.id] ?? false;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: parentColor.withOpacity(0.15),
                                  child: Text(
                                    "${idx + 1}",
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: parentColor),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    q.question,
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : AppColors.textDark),
                                  ),
                                ),
                                IconButton(
                                  onPressed: isReplacing ? null : () => _replaceQuestion(idx),
                                  icon: isReplacing
                                      ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: parentColor))
                                      : Icon(Icons.refresh_rounded, color: parentColor, size: 20),
                                  tooltip: "Vymeniť túto otázku",
                                ),
                              ],
                            ),
                            if (q.type == 'multiple_choice' && q.options != null) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: q.options!.map((opt) {
                                  final isCorrect = opt == q.correctAnswer;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isCorrect ? Colors.green.withOpacity(0.15) : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                                      border: Border.all(color: isCorrect ? Colors.green : (isDark ? Colors.white24 : Colors.grey.shade300)),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      opt,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isCorrect ? FontWeight.bold : FontWeight.normal,
                                        color: isCorrect ? (isDark ? Colors.greenAccent : Colors.green.shade800) : (isDark ? Colors.white70 : Colors.grey.shade800),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ] else if (q.correctAnswer != null && q.correctAnswer!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                "Správna odpoveď: ${q.correctAnswer}",
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green),
                              ),
                            ],
                            if (q.explanation != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                "💡 ${q.explanation}",
                                style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.grey.shade600, fontStyle: FontStyle.italic),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAssigning ? null : () => _assignTest(isPrintMode: true),
                    icon: const Icon(Icons.print_rounded, size: 16),
                    label: const Text("Tlačiť 🖨️", style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? Colors.white : parentColor,
                      side: BorderSide(color: isDark ? Colors.white24 : parentColor.withOpacity(0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isAssigning ? null : () => _assignTest(isPrintMode: false),
                    icon: _isAssigning
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.send_rounded, color: Colors.white, size: 16),
                    label: const Text("Odoslať 🚀", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: parentColor,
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
  }
}
