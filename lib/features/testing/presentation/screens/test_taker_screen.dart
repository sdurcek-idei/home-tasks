import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/test_provider.dart';
import '../../data/models/test_model.dart';


// Confetti Particle & Overlay for celebration
class ConfettiParticle {
  double x;
  double y;
  double size;
  Color color;
  double speed;
  double angle;
  double rotationSpeed;
  double rotation;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.color,
    required this.speed,
    required this.angle,
    required this.rotationSpeed,
    required this.rotation,
  });
}

class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<ConfettiParticle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addListener(() {
        _updateParticles();
      });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initParticles();
      _controller.repeat();
    });
  }

  void _initParticles() {
    final size = MediaQuery.of(context).size;
    final colors = [
      Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.pink, Colors.purple, Colors.orange
    ];
    for (int i = 0; i < 80; i++) {
      _particles.add(ConfettiParticle(
        x: _random.nextDouble() * size.width,
        y: -_random.nextDouble() * 300,
        size: _random.nextDouble() * 12 + 6,
        color: colors[_random.nextInt(colors.length)],
        speed: _random.nextDouble() * 3 + 2,
        angle: _random.nextDouble() * pi / 4 - pi / 8 + pi / 2, // downwards
        rotationSpeed: _random.nextDouble() * 4 - 2,
        rotation: _random.nextDouble() * pi * 2,
      ));
    }
  }

  void _updateParticles() {
    final size = MediaQuery.of(context).size;
    setState(() {
      for (var p in _particles) {
        p.x += cos(p.angle) * p.speed;
        p.y += sin(p.angle) * p.speed;
        p.rotation += p.rotationSpeed * 0.05;

        if (p.y > size.height) {
          p.y = -20;
          p.x = _random.nextDouble() * size.width;
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: ConfettiPainter(_particles),
        size: Size.infinite,
      ),
    );
  }
}

class ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;

  ConfettiPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (var p in particles) {
      paint.color = p.color;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);

      if (p.size % 2 == 0) {
        canvas.drawRect(Rect.fromLTWH(-p.size / 2, -p.size / 2, p.size, p.size), paint);
      } else {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Main Test Taker Screen
class TestTakerScreen extends StatefulWidget {
  final TestModel test;
  final bool isReviewMode;

  const TestTakerScreen({
    super.key,
    required this.test,
    this.isReviewMode = false,
  });

  @override
  State<TestTakerScreen> createState() => _TestTakerScreenState();
}

class _TestTakerScreenState extends State<TestTakerScreen> {
  int _currentQuestionIndex = 0;
  late List<TestQuestionModel> _questions;
  bool _isSubmitted = false;
  bool _isSubmitting = false;

  // Matching question state
  String? _selectedLeft;
  String? _selectedRight;
  late Map<String, List<String>> _shuffledRightItemsMap; // question.id -> shuffled values

  @override
  void initState() {
    super.initState();
    _isSubmitted = widget.test.status == 'completed';

    // Copy questions to avoid mutating provider state immediately
    _questions = widget.test.questions.map((q) => TestQuestionModel(
      id: q.id,
      type: q.type,
      question: q.question,
      options: q.options != null ? List<String>.from(q.options!) : null,
      pairs: q.pairs != null ? Map<String, String>.from(q.pairs!) : null,
      correctAnswer: q.correctAnswer,
      explanation: q.explanation,
      childAnswer: q.childAnswer,
      childAnswerPairs: q.childAnswerPairs != null ? Map<String, String>.from(q.childAnswerPairs!) : null,
      isCorrect: q.isCorrect,
    )).toList();

    // Prepare shuffled right items for matching questions
    _shuffledRightItemsMap = {};
    for (var q in _questions) {
      if (q.type == 'matching' && q.pairs != null) {
        final values = q.pairs!.values.toList();
        values.shuffle();
        _shuffledRightItemsMap[q.id] = values;
      }
    }
  }

  void _selectMultipleChoice(String option) {
    if (widget.isReviewMode || _isSubmitted) return;
    setState(() {
      _questions[_currentQuestionIndex].childAnswer = option;
    });
  }

  void _textAnswerChanged(String text) {
    if (widget.isReviewMode || _isSubmitted) return;
    setState(() {
      _questions[_currentQuestionIndex].childAnswer = text;
    });
  }

  void _matchPair(String left, String right) {
    if (widget.isReviewMode || _isSubmitted) return;
    final q = _questions[_currentQuestionIndex];
    final currentPairs = q.childAnswerPairs ?? {};

    // Remove existing connections for these items
    currentPairs.remove(left);
    currentPairs.removeWhere((key, val) => val == right);

    currentPairs[left] = right;
    setState(() {
      q.childAnswerPairs = Map<String, String>.from(currentPairs);
      _selectedLeft = null;
      _selectedRight = null;
    });
  }

  void _clearMatch(String left) {
    if (widget.isReviewMode || _isSubmitted) return;
    final q = _questions[_currentQuestionIndex];
    if (q.childAnswerPairs != null) {
      setState(() {
        q.childAnswerPairs!.remove(left);
      });
    }
  }

  Future<void> _submitTest() async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isSk = langProvider.languageCode == 'sk';

    // Check if any answers are missing
    bool missing = false;
    for (var q in _questions) {
      if (q.type == 'matching') {
        final answeredLength = q.childAnswerPairs?.length ?? 0;
        final requiredLength = q.pairs?.length ?? 0;
        if (answeredLength < requiredLength) missing = true;
      } else {
        if (q.childAnswer == null || q.childAnswer!.trim().isEmpty) missing = true;
      }
    }

    if (missing) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
      final kidColor = AppColors.getThemeColorByIndex(authProvider.currentUser?.themeIndex ?? 2);
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isSk ? "Nezodpovedané otázky" : "Unanswered Questions",
            style: TextStyle(color: isDark ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold),
          ),
          content: Text(
            isSk 
                ? "Niektoré otázky nemáš zodpovedané. Chceš aj tak odovzdať test?" 
                : "Some questions are unanswered. Do you want to submit anyway?",
            style: TextStyle(color: isDark ? Colors.white70 : AppColors.textDark),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(isSk ? "Pokračovať v teste" : "Keep working", style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: kidColor),
              child: Text(isSk ? "Odovzdať" : "Submit", style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final testProvider = Provider.of<TestProvider>(context, listen: false);

      await testProvider.submitTestAnswers(
        familyId: authProvider.currentUser?.familyId ?? widget.test.parentId,
        childId: widget.test.childId,
        test: widget.test,
        answeredQuestions: _questions,
        authProvider: authProvider,
      );

      if (!mounted) return;
      setState(() {
        _isSubmitted = true;
        _isSubmitting = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Chyba odovzdania: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Color _getSubjectColor(String subject, {Color? fallbackColor}) {
    final sub = subject.toLowerCase();
    if (sub.contains('mat')) return Colors.orange;
    if (sub.contains('slov') || sub.contains('jaz')) return Colors.indigo;
    if (sub.contains('ang') || sub.contains('eng')) return Colors.green;
    if (sub.contains('prv')) return Colors.teal;
    return fallbackColor ?? AppColors.childPrimary;
  }

  // Transcription photo state
  String? _pickedPhotoPath;
  bool _isUploadingPhoto = false;

  Future<void> _pickTranscriptionPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final img = await picker.pickImage(source: source, maxWidth: 1200, maxHeight: 1200, imageQuality: 85);
      if (img != null && mounted) {
        setState(() {
          _pickedPhotoPath = img.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Chyba výberu fotky: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _submitTranscriptionPhoto() async {
    if (_pickedPhotoPath == null) return;
    setState(() {
      _isUploadingPhoto = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final testProvider = Provider.of<TestProvider>(context, listen: false);
      await testProvider.submitTranscriptionPhoto(
        familyId: authProvider.currentUser?.familyId ?? widget.test.parentId,
        testId: widget.test.id,
        photoUrl: _pickedPhotoPath!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Odfotený diktát bol odoslaný rodičom na kontrolu! 📷"),
            backgroundColor: AppColors.approved,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Chyba: $e"), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final kidThemeIndex = authProvider.currentUser?.themeIndex ?? 2;
    final kidColor = AppColors.getThemeColorByIndex(kidThemeIndex);
    final kidGradient = AppColors.getThemeGradientByIndex(kidThemeIndex);
    final isSk = langProvider.languageCode == 'sk';
    final subjectColor = _getSubjectColor(widget.test.subject, fallbackColor: kidColor);

    if (widget.test.isTranscription) {
      return _buildTranscriptionScreen(isSk, subjectColor, isDark: isDark, kidColor: kidColor, kidGradient: kidGradient);
    }

    if (_isSubmitted && !widget.isReviewMode) {
      return _buildScorecardScreen(isSk, subjectColor, isDark: isDark, kidColor: kidColor);
    }

    if (widget.isReviewMode) {
      return _buildReviewListScreen(isSk, subjectColor, isDark: isDark, kidColor: kidColor, kidGradient: kidGradient);
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
        appBar: AppBar(title: Text(widget.test.title)),
        body: Center(
          child: Text(
            isSk ? "Tento test neobsahuje žiadne otázky." : "This test has no questions.",
            style: TextStyle(color: isDark ? Colors.white70 : AppColors.textDark),
          ),
        ),
      );
    }

    final q = _questions[_currentQuestionIndex];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      appBar: AppBar(
        title: Text(widget.test.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: kidGradient,
          ),
        ),
      ),
      body: _isSubmitting
          ? Center(child: CircularProgressIndicator(color: kidColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  // Progress indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isSk ? "Otázka ${_currentQuestionIndex + 1} z ${_questions.length}" : "Question ${_currentQuestionIndex + 1} of ${_questions.length}",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : AppColors.textLight),
                      ),
                      Text(
                        "${((_currentQuestionIndex + 1) / _questions.length * 100).round()}%",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kidColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (_currentQuestionIndex + 1) / _questions.length,
                      backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                      color: kidColor,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Question Card
                  Card(
                    color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(color: isDark ? Colors.white.withOpacity(0.15) : Colors.transparent),
                    ),
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            q.question,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.textDark,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 28),
                          _buildQuestionInputWidget(q, kidColor, isDark: isDark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Navigation buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button
                      Opacity(
                        opacity: _currentQuestionIndex > 0 ? 1.0 : 0.0,
                        child: TextButton.icon(
                          onPressed: _currentQuestionIndex > 0
                              ? () {
                                  setState(() {
                                    _currentQuestionIndex--;
                                    _selectedLeft = null;
                                    _selectedRight = null;
                                  });
                                }
                              : null,
                          icon: Icon(Icons.arrow_back_rounded, color: isDark ? Colors.white70 : AppColors.textLight),
                          label: Text(isSk ? "Späť" : "Back", style: TextStyle(color: isDark ? Colors.white70 : AppColors.textLight, fontWeight: FontWeight.bold)),
                        ),
                      ),

                      // Next / Submit Button
                      ElevatedButton(
                        onPressed: () {
                          if (_currentQuestionIndex < _questions.length - 1) {
                            setState(() {
                              _currentQuestionIndex++;
                              _selectedLeft = null;
                              _selectedRight = null;
                            });
                          } else {
                            _submitTest();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kidColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _currentQuestionIndex < _questions.length - 1
                                  ? (isSk ? "Ďalej" : "Next")
                                  : (isSk ? "Odovzdať test 🎉" : "Submit Test 🎉"),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            if (_currentQuestionIndex < _questions.length - 1) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildQuestionInputWidget(TestQuestionModel q, Color subjectColor, {bool isDark = false}) {
    switch (q.type) {
      case 'multiple_choice':
        final options = q.options ?? [];
        return Column(
          children: options.map((opt) {
            final isSelected = q.childAnswer == opt;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              width: double.infinity,
              child: InkWell(
                onTap: () => _selectMultipleChoice(opt),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? subjectColor.withOpacity(isDark ? 0.2 : 0.08)
                        : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                    border: Border.all(
                      color: isSelected ? subjectColor : (isDark ? Colors.white24 : Colors.grey.shade200),
                      width: isSelected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? subjectColor : (isDark ? Colors.white54 : Colors.grey.shade400),
                            width: 2,
                          ),
                          color: isSelected ? subjectColor : Colors.transparent,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, size: 16, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          opt,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );

      case 'fill_in_the_blank':
        final parts = q.question.split('_');
        final controller = TextEditingController(text: q.childAnswer ?? '');
        controller.selection = TextSelection.fromPosition(TextPosition(offset: controller.text.length));

        if (q.question.contains('_')) {
          return Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              children: [
                Text(
                  parts[0],
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                ),
                Container(
                  width: 70,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  child: TextField(
                    controller: controller,
                    maxLength: 15,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      isDense: true,
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: subjectColor, width: 2.5)),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey, width: 1.5)),
                    ),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: subjectColor),
                    onChanged: _textAnswerChanged,
                  ),
                ),
                if (parts.length > 1)
                  Text(
                    parts[1],
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                  ),
              ],
            ),
          );
        } else {
          return TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Doplň odpoveď',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
            onChanged: _textAnswerChanged,
          );
        }

      case 'matching':
        final leftItems = q.pairs?.keys.toList() ?? [];
        final rightItems = _shuffledRightItemsMap[q.id] ?? [];
        final currentPairs = q.childAnswerPairs ?? {};

        // Match color scheme for connections
        final connectionColors = [
          Colors.blue,
          Colors.green,
          Colors.orange,
          Colors.purple,
          Colors.pink,
        ];

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left column (Slovak)
            Expanded(
              child: Column(
                children: leftItems.map((leftItem) {
                  final matchedRightValue = currentPairs[leftItem];
                  final isMatched = matchedRightValue != null;
                  final matchIndex = isMatched ? leftItems.indexOf(leftItem) % connectionColors.length : -1;
                  final connectionColor = isMatched ? connectionColors[matchIndex] : null;

                  final isSelected = _selectedLeft == leftItem;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    width: double.infinity,
                    child: InkWell(
                      onTap: () {
                        if (isMatched) {
                          _clearMatch(leftItem);
                        } else {
                          setState(() {
                            _selectedLeft = leftItem;
                          });
                          if (_selectedRight != null) {
                            _matchPair(leftItem, _selectedRight!);
                          }
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isMatched
                              ? connectionColor!.withOpacity(isDark ? 0.2 : 0.08)
                              : (isSelected ? subjectColor.withOpacity(isDark ? 0.15 : 0.05) : (isDark ? Colors.white.withOpacity(0.05) : Colors.white)),
                          border: Border.all(
                            color: isMatched 
                                ? connectionColor! 
                                : (isSelected ? subjectColor : (isDark ? Colors.white24 : Colors.grey.shade200)),
                            width: (isSelected || isMatched) ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                leftItem,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
                              ),
                            ),
                            if (isMatched) ...[
                              Icon(Icons.link, color: connectionColor, size: 18),
                            ] else if (isSelected) ...[
                              Icon(Icons.radio_button_checked, color: subjectColor, size: 18),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 20),
            // Right column (English / Shuffled)
            Expanded(
              child: Column(
                children: rightItems.map((rightItem) {
                  // Find if this right value is matched
                  String? matchedLeftKey;
                  currentPairs.forEach((key, val) {
                    if (val == rightItem) matchedLeftKey = key;
                  });

                  final isMatched = matchedLeftKey != null;
                  final matchIndex = isMatched ? leftItems.indexOf(matchedLeftKey!) % connectionColors.length : -1;
                  final connectionColor = isMatched ? connectionColors[matchIndex] : null;

                  final isSelected = _selectedRight == rightItem;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    width: double.infinity,
                    child: InkWell(
                      onTap: () {
                        if (isMatched) {
                          _clearMatch(matchedLeftKey!);
                        } else {
                          setState(() {
                            _selectedRight = rightItem;
                          });
                          if (_selectedLeft != null) {
                            _matchPair(_selectedLeft!, rightItem);
                          }
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isMatched
                              ? connectionColor!.withOpacity(isDark ? 0.2 : 0.08)
                              : (isSelected ? subjectColor.withOpacity(isDark ? 0.15 : 0.05) : (isDark ? Colors.white.withOpacity(0.05) : Colors.white)),
                          border: Border.all(
                            color: isMatched 
                                ? connectionColor! 
                                : (isSelected ? subjectColor : (isDark ? Colors.white24 : Colors.grey.shade200)),
                            width: (isSelected || isMatched) ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (isMatched) ...[
                              Icon(Icons.link, color: connectionColor, size: 18),
                            ] else if (isSelected) ...[
                              Icon(Icons.radio_button_checked, color: subjectColor, size: 18),
                            ],
                            Expanded(
                              child: Text(
                                rightItem,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
                                textAlign: TextAlign.right,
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
          ],
        );

      case 'open_ended':
        final controller = TextEditingController(text: q.childAnswer ?? '');
        controller.selection = TextSelection.fromPosition(TextPosition(offset: controller.text.length));
        
        final isNumeric = int.tryParse(q.correctAnswer ?? '') != null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
              textAlign: TextAlign.center,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Zadaj odpoveď...',
                hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: subjectColor, width: 2),
                ),
              ),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
              onChanged: _textAnswerChanged,
            ),
          ],
        );

      default:
        return const SizedBox();
    }
  }

  // Confetti scorecard view
  Widget _buildScorecardScreen(bool isSk, Color subjectColor, {bool isDark = false, Color? kidColor}) {
    final activeColor = kidColor ?? subjectColor;
    // Find completed test from provider to show actual final grading
    final testProvider = context.watch<TestProvider>();
    final testData = testProvider.tests.firstWhere((e) => e.id == widget.test.id, orElse: () => widget.test);
    
    final score = testData.score ?? 0;
    final points = testData.pointsEarned ?? 0;
    
    // Choose celebratory message
    String title = "Koniec testu! 🏁";
    String subtitle = "Hotovo. Poďme sa pozrieť, ako sa ti darilo!";
    if (score == 100) {
      title = "Dokonalé! 🏆🎉";
      subtitle = "Neuveriteľné, vyriešil si všetky príklady správne!";
    } else if (score >= 75) {
      title = "Super práca! ⭐👏";
      subtitle = "Skvelý výsledok, tvoji rodičia budú mať radosť!";
    } else if (score >= 50) {
      title = "Dobrá snaha! 👍";
      subtitle = "Pekne si zabojoval. Vždy sa dá ešte zlepšiť!";
    } else {
      title = "Skús to znova! 💪";
      subtitle = "Nevadí, každý niekedy robí chyby. Precvičuj ďalej!";
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 32),
                  // Celebrate Icon
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: activeColor.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      score >= 75 ? Icons.military_tech_rounded : Icons.emoji_events_rounded,
                      color: activeColor,
                      size: 72,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: isDark ? Colors.white : AppColors.textDark),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 15, color: isDark ? Colors.white70 : AppColors.textLight),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // Score gauge & points
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Score Card
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade100),
                          ),
                          child: Column(
                            children: [
                              Text(
                                isSk ? "ÚSPEŠNOSŤ" : "SCORE",
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white60 : AppColors.textLight),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "$score%",
                                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: activeColor),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Points Card
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade100),
                          ),
                          child: Column(
                            children: [
                              Text(
                                isSk ? "ZÍSKANÉ HVIEZDY" : "STARS EARNED",
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white60 : AppColors.textLight),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "+$points ⭐",
                                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.kidsYellow),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Section Title
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      isSk ? "Prehľad otázok" : "Questions Review",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Mini reviews of questions
                  ..._questions.map((q) {
                    final isCorrect = q.isCorrect ?? false;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isCorrect ? Colors.green.withOpacity(0.5) : Colors.red.withOpacity(0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                color: isCorrect ? Colors.green : Colors.red,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  q.question,
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (q.type == 'matching') ...[
                            Text(
                              isSk ? "Tvoje spárovanie:" : "Your matching:",
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : AppColors.textDark),
                            ),
                            const SizedBox(height: 4),
                            ...(q.childAnswerPairs ?? {}).entries.map((e) {
                              final correctRightVal = q.pairs?[e.key];
                              final pairIsCorrect = correctRightVal == e.value;
                              return Text(
                                "  • ${e.key} ➔ ${e.value} " + (pairIsCorrect ? "✅" : "❌ (správne: $correctRightVal)"),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: pairIsCorrect ? (isDark ? Colors.greenAccent : Colors.green.shade800) : (isDark ? Colors.redAccent : Colors.red.shade800),
                                ),
                              );
                            }).toList(),
                          ] else ...[
                            RichText(
                              text: TextSpan(
                                style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : AppColors.textDark),
                                children: [
                                  TextSpan(text: isSk ? "Tvoja odpoveď: " : "Your answer: "),
                                  TextSpan(
                                    text: q.childAnswer ?? (isSk ? '(Nezodpovedané)' : '(Unanswered)'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isCorrect ? Colors.green : Colors.red,
                                    ),
                                  ),
                                  if (!isCorrect) ...[
                                    TextSpan(text: isSk ? "  •  Správna: " : "  •  Correct: "),
                                    TextSpan(
                                      text: q.correctAnswer ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          if (q.explanation != null && q.explanation!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.blue.withOpacity(0.15) : Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "💡 ${q.explanation}",
                                style: TextStyle(fontSize: 12, color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.4),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 24),

                  // Close button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: activeColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(isSk ? "Zavrieť test 🏠" : "Close 🏠", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          // Confetti overlay celebrates success!
          if (score >= 50) const ConfettiOverlay(),
        ],
      ),
    );
  }

  // Review screen for previously completed tests
  Widget _buildReviewListScreen(bool isSk, Color subjectColor, {bool isDark = false, Color? kidColor, Gradient? kidGradient}) {
    final activeColor = kidColor ?? subjectColor;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      appBar: AppBar(
        title: Text(widget.test.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: kidGradient ?? AppColors.childGradient,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Score Header Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.transparent),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    isSk ? "DOSIAHNUTÉ SKÓRE" : "FINAL SCORE",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white60 : AppColors.textLight),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${widget.test.score ?? 0}%",
                    style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: activeColor),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star_rounded, color: AppColors.kidsYellow, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        isSk ? "Odmena: +${widget.test.pointsEarned ?? 0} hviezd" : "Reward: +${widget.test.pointsEarned ?? 0} stars",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              isSk ? "Otázky a vysvetlenia:" : "Questions & Explanations:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
            ),
            const SizedBox(height: 12),

            ..._questions.map((q) {
              final isCorrect = q.isCorrect ?? false;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isCorrect ? Colors.green.withOpacity(0.5) : Colors.red.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                          color: isCorrect ? Colors.green : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            q.question,
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (q.type == 'matching') ...[
                      Text(
                        isSk ? "Spárovanie:" : "Matching:",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : AppColors.textDark),
                      ),
                      const SizedBox(height: 4),
                      ...(q.childAnswerPairs ?? {}).entries.map((e) {
                        final correctRightVal = q.pairs?[e.key];
                        final pairIsCorrect = correctRightVal == e.value;
                        return Text(
                          "  • ${e.key} ➔ ${e.value} " + (pairIsCorrect ? "✅" : "❌ (správne: $correctRightVal)"),
                          style: TextStyle(
                            fontSize: 12,
                            color: pairIsCorrect ? (isDark ? Colors.greenAccent : Colors.green.shade800) : (isDark ? Colors.redAccent : Colors.red.shade800),
                          ),
                        );
                      }).toList(),
                    ] else ...[
                      RichText(
                        text: TextSpan(
                          style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : AppColors.textDark),
                          children: [
                            TextSpan(text: isSk ? "Tvoja odpoveď: " : "Your answer: "),
                            TextSpan(
                              text: q.childAnswer ?? (isSk ? '(Nezodpovedané)' : '(Unanswered)'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCorrect ? Colors.green : Colors.red,
                              ),
                            ),
                            if (!isCorrect) ...[
                              TextSpan(text: isSk ? "  •  Správna: " : "  •  Correct: "),
                              TextSpan(
                                text: q.correctAnswer ?? '',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (q.explanation != null && q.explanation!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.blue.withOpacity(0.15) : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "💡 ${q.explanation}",
                          style: TextStyle(fontSize: 12, color: isDark ? Colors.blue.shade200 : Colors.blue.shade900, height: 1.4),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),

            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: activeColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(isSk ? "Späť na zoznam" : "Back to List", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptionScreen(bool isSk, Color subjectColor, {bool isDark = false, Color? kidColor, Gradient? kidGradient}) {
    final status = widget.test.status;
    final activeColor = kidColor ?? subjectColor;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      appBar: AppBar(
        title: Text(widget.test.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: kidGradient ?? AppColors.childGradient,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Reward Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.transparent),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit_note_rounded, color: Colors.amber, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSk ? "Prepísové cvičenie" : "Handwriting Dictation",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                        ),
                        Text(
                          "Odmena: +${widget.test.rewardPoints} ⭐",
                          style: const TextStyle(fontSize: 13, color: Colors.amber, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Text Card to transcribe
            Card(
              color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: isDark ? Colors.white.withOpacity(0.15) : Colors.transparent),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.menu_book_rounded, color: activeColor, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          isSk ? "Prepíš tento text rukou na papier:" : "Copy this text by hand on paper:",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : AppColors.textLight),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? Colors.white24 : Colors.grey.shade200),
                      ),
                      child: Text(
                        widget.test.transcriptionText ?? "Bolo raz jedno kráľovstvo...",
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.6,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.textDark,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Submission / Status Section
            if (status == 'completed' || status == 'graded') ...[
              // Graded Status Display
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.approved.withOpacity(0.4)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.stars_rounded, color: Colors.amber, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      "Skontrolované a ohodnotené! 🎉",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.greenAccent : Colors.green.shade800),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Column(
                          children: [
                            const Text("Známka", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            Text(
                              "${widget.test.grade ?? 1}",
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: activeColor),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            const Text("Počet chýb", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            Text(
                              "${widget.test.errorCount ?? 0}",
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.red),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            const Text("Získané body", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            Text(
                              "+${widget.test.pointsEarned ?? 0} ⭐",
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.amber),
                            ),
                          ],
                        ),

                      ],
                    ),
                    if (widget.test.parentFeedback != null && widget.test.parentFeedback!.isNotEmpty) ...[
                      Divider(height: 24, color: isDark ? Colors.white12 : Colors.grey.shade200),
                      Text(
                        "Odkaz od rodiča: \"${widget.test.parentFeedback}\"",
                        style: TextStyle(fontStyle: FontStyle.italic, fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.textDark),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (status == 'submitted') ...[
              // Submitted Status Display
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.amber.withOpacity(0.12) : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.hourglass_top_rounded, color: Colors.amber, size: 40),
                    const SizedBox(height: 8),
                    const Text(
                      "Fotka bola odoslaná rodičovi! ⏳",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.amber),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Rodič tvoju prácu čoskoro skontroluje a pridelí ti body.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : AppColors.textLight),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Pending status: Upload Photo Proof
              Card(
                color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: isDark ? Colors.white.withOpacity(0.15) : Colors.transparent),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        "Odfotografuj prepísaný text:",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickTranscriptionPhoto(ImageSource.camera),
                              icon: Icon(Icons.camera_alt_rounded, color: activeColor),
                              label: Text("Odfotiť 📷", style: TextStyle(color: isDark ? Colors.white : activeColor)),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: activeColor.withOpacity(0.5)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickTranscriptionPhoto(ImageSource.gallery),
                              icon: Icon(Icons.photo_library_rounded, color: activeColor),
                              label: Text("Z galérie 🖼️", style: TextStyle(color: isDark ? Colors.white : activeColor)),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: activeColor.withOpacity(0.5)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_pickedPhotoPath != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.withOpacity(0.4)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  "Fotka priložená! Klikni nižšie pre odoslanie.",
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: (_pickedPhotoPath == null || _isUploadingPhoto)
                              ? null
                              : _submitTranscriptionPhoto,
                          icon: _isUploadingPhoto
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.send_rounded, color: Colors.white),
                          label: Text(
                            isSk ? "Odovzdať rodičovi na kontrolu 🚀" : "Submit to Parent 🚀",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: activeColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

