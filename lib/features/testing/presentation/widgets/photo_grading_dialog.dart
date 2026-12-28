import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/test_model.dart';
import '../providers/test_provider.dart';

class DrawingLine {
  final List<Offset> points;
  final Color color;
  final double strokeWidth;

  DrawingLine({
    required this.points,
    this.color = Colors.red,
    this.strokeWidth = 4.0,
  });
}

class DrawingPainter extends CustomPainter {
  final List<DrawingLine> lines;

  DrawingPainter(this.lines);

  @override
  void paint(Canvas canvas, Size size) {
    for (var line in lines) {
      final paint = Paint()
        ..color = line.color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = line.strokeWidth
        ..style = PaintingStyle.stroke;

      for (int i = 0; i < line.points.length - 1; i++) {
        if (line.points[i] != Offset.zero && line.points[i + 1] != Offset.zero) {
          canvas.drawLine(line.points[i], line.points[i + 1], paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class PhotoGradingDialog extends StatefulWidget {
  final String familyId;
  final TestModel test;

  const PhotoGradingDialog({
    super.key,
    required this.familyId,
    required this.test,
  });

  @override
  State<PhotoGradingDialog> createState() => _PhotoGradingDialogState();
}

class _PhotoGradingDialogState extends State<PhotoGradingDialog> {
  final List<DrawingLine> _lines = [];
  DrawingLine? _currentLine;
  int _errorCount = 0;
  final _feedbackController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  int get _computedGrade {
    if (_errorCount >= 8) return 5;
    if (_errorCount >= 6) return 4;
    if (_errorCount >= 4) return 3;
    if (_errorCount >= 2) return 2;
    return 1;
  }

  double get _multiplier {
    switch (_computedGrade) {
      case 1: return 1.0;
      case 2: return 0.8;
      case 3: return 0.6;
      case 4: return 0.4;
      case 5: return 0.0;
      default: return 1.0;
    }
  }

  int get _earnedPoints {
    return (widget.test.rewardPoints * _multiplier).round();
  }

  Future<void> _submitGrading() async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      final testProvider = Provider.of<TestProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      await testProvider.gradeTranscriptionTest(
        familyId: widget.familyId,
        childId: widget.test.childId,
        testId: widget.test.id,
        errorCount: _errorCount,
        gradedPhotoUrl: widget.test.submittedPhotoUrl ?? 'graded_canvas',
        parentFeedback: _feedbackController.text,
        authProvider: authProvider,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Hodnotenie bolo odoslané! Známka $_computedGrade (+$_earnedPoints ⭐)"),
            backgroundColor: AppColors.approved,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Chyba uložitia hodnotenia: $e"), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final authProvider = Provider.of<AuthProvider>(context);
    final parentColor = AppColors.getThemeColorByIndex(authProvider.currentUser?.themeIndex ?? 0);

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 650),
        padding: const EdgeInsets.all(20),

        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.draw_rounded, color: parentColor, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Opraviť a ohodnotiť: ${widget.test.title}",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : AppColors.textDark),
                  ),
                ],
              ),
              Divider(color: isDark ? Colors.white12 : Colors.grey.shade200),

              // Transcription text context reference
              if (widget.test.transcriptionText != null) ...[
                Text("Zadanie / Vzorový text:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDark ? Colors.white : AppColors.textDark)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(10),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.blue.withOpacity(0.15) : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isDark ? Colors.blue.withOpacity(0.35) : Colors.blue.shade200),
                  ),
                  child: Text(
                    widget.test.transcriptionText!,
                    style: TextStyle(fontSize: 13, height: 1.4, color: isDark ? Colors.white : AppColors.textDark),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              Text("Odfotená práca dieťaťa (Kresli červeným pero pre opravu):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : AppColors.textDark)),
              const SizedBox(height: 8),

              // Drawing Canvas Container
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 260,
                  width: double.infinity,
                  color: Colors.amber.shade50,
                  child: Stack(
                    children: [
                      // Paper text illustration / placeholder
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.article_rounded, size: 48, color: Colors.amber),
                              const SizedBox(height: 8),
                              Text(
                                "Rukopis dieťaťa (Fotka #1)",
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.test.transcriptionText ?? "Bolo raz jedno kráľovstvo. Žil tam bystrý princ...",
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 14, color: AppColors.textDark),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Interactive Drawing Canvas
                      GestureDetector(
                        onPanStart: (details) {
                          setState(() {
                            _currentLine = DrawingLine(points: [details.localPosition]);
                            _lines.add(_currentLine!);
                          });
                        },
                        onPanUpdate: (details) {
                          setState(() {
                            _currentLine?.points.add(details.localPosition);
                          });
                        },
                        onPanEnd: (details) {
                          setState(() {
                            _currentLine = null;
                          });
                        },
                        child: CustomPaint(
                          painter: DrawingPainter(_lines),
                          size: Size.infinite,
                        ),
                      ),
                      // Canvas controls overlay
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Row(
                          children: [
                            IconButton.filledTonal(
                              onPressed: _lines.isEmpty ? null : () => setState(() => _lines.removeLast()),
                              icon: const Icon(Icons.undo_rounded, size: 18),
                              tooltip: "Späť",
                            ),
                            const SizedBox(width: 4),
                            IconButton.filledTonal(
                              onPressed: _lines.isEmpty ? null : () => setState(() => _lines.clear()),
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              tooltip: "Vymazať kresby",
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Error count & grade calculation banner
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Počet chýb:", style: TextStyle(fontWeight: FontWeight.bold)),
                          Row(
                            children: [
                              IconButton(
                                onPressed: _errorCount > 0 ? () => setState(() => _errorCount--) : null,
                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                              ),
                              Text(
                                "$_errorCount",
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                              ),
                              IconButton(
                                onPressed: () => setState(() => _errorCount++),
                                icon: const Icon(Icons.add_circle_outline, color: Colors.red),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: parentColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: parentColor.withOpacity(0.35)),
                    ),
                    child: Column(
                      children: [
                        Text("Známka: $_computedGrade", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: parentColor)),
                        Text("+$_earnedPoints ⭐", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.amber)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _feedbackController,
                style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                decoration: InputDecoration(
                  labelText: "Poznámka / Odkaz pre dieťa",
                  hintText: "napr. Pekné písmo, dávaj pozor na mäkčene v slovách!",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Zrušiť", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submitGrading,
                    icon: _isSubmitting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                    label: const Text("Odoslať hodnotenie ✏️", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: parentColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
}
