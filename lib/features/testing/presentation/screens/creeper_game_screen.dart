import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:confetti/confetti.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/creeper_quest_model.dart';
import '../../data/services/learning_progress_service.dart';
import '../providers/creeper_provider.dart';

class CreeperGameScreen extends StatefulWidget {
  final CreeperQuestModel quest;

  const CreeperGameScreen({
    super.key,
    required this.quest,
  });

  @override
  State<CreeperGameScreen> createState() => _CreeperGameScreenState();
}

class _CreeperGameScreenState extends State<CreeperGameScreen> with TickerProviderStateMixin {
  int _currentWordIndex = 0;
  int _totalMistakes = 0;
  final Set<String> _guessedLetters = {};
  bool _isWordSolved = false;
  bool _isQuestFinished = false;
  bool _hasExploded = false;
  LearningAttemptResult? _attemptResult;
  bool _isSavingResult = false;

  late AnimationController _shakeController;
  late AnimationController _pulseController;
  late ConfettiController _confettiController;

  static const List<List<String>> _keyboardRows = [
    ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
    ['Z', 'X', 'C', 'V', 'B', 'N', 'M'],
  ];

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  CreeperWordModel get _currentWord => widget.quest.words[_currentWordIndex];

  bool _isLetterRequired(String ch) => RegExp(r'^[A-Z]$').hasMatch(ch);

  bool _checkWordSolved() {
    for (final ch in _currentWord.word.toUpperCase().split('')) {
      if (_isLetterRequired(ch) && !_guessedLetters.contains(ch)) {
        return false;
      }
    }
    return true;
  }

  void _handleLetterTap(String letter) {
    if (_isWordSolved || _isQuestFinished || _hasExploded) return;
    if (_guessedLetters.contains(letter)) return;

    final targetWord = _currentWord.word.toUpperCase();
    final isHit = targetWord.contains(letter);

    setState(() {
      _guessedLetters.add(letter);
      if (!isHit) {
        _totalMistakes++;
      }
    });

    if (isHit) {
      HapticFeedback.lightImpact();
      if (_checkWordSolved()) {
        HapticFeedback.mediumImpact();
        setState(() {
          _isWordSolved = true;
        });
      }
    } else {
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0);
      if (_totalMistakes >= widget.quest.maxMistakes) {
        _triggerExplosion();
      }
    }
  }

  Future<void> _triggerExplosion() async {
    HapticFeedback.vibrate();
    setState(() {
      _hasExploded = true;
      _isSavingResult = true;
    });

    await _saveResultToProvider(won: false);
  }

  Future<void> _goToNextWord() async {
    if (_currentWordIndex + 1 < widget.quest.words.length) {
      setState(() {
        _currentWordIndex++;
        _guessedLetters.clear();
        _isWordSolved = false;
      });
    } else {
      _confettiController.play();
      setState(() {
        _isQuestFinished = true;
        _isSavingResult = true;
      });
      await _saveResultToProvider(won: true);
    }
  }

  Future<void> _saveResultToProvider({required bool won}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final creeperProvider = Provider.of<CreeperProvider>(context, listen: false);
      final user = authProvider.currentUser;
      if (user != null && !user.isParent) {
        final familyId = user.familyId ?? user.parentId ?? user.uid;
        final result = await creeperProvider.recordQuestResult(
          familyId: familyId,
          childId: user.uid,
          quest: widget.quest,
          won: won,
          totalMistakes: _totalMistakes,
          authProvider: authProvider,
        );
        if (mounted) {
          setState(() {
            _attemptResult = result;
            _isSavingResult = false;
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('Error saving Creeper result: $e');
    }
    if (mounted) {
      setState(() {
        _isSavingResult = false;
      });
    }
  }

  void _restartGame() {
    setState(() {
      _currentWordIndex = 0;
      _totalMistakes = 0;
      _guessedLetters.clear();
      _isWordSolved = false;
      _isQuestFinished = false;
      _hasExploded = false;
      _attemptResult = null;
      _isSavingResult = false;
    });
  }

  String _getCreeperMoodLabel(bool isSk) {
    final ratio = _totalMistakes / max(1, widget.quest.maxMistakes);
    if (_hasExploded) return isSk ? '💥 KABOOM! Creeper vybuchol!' : '💥 KABOOM! Creeper exploded!';
    if (ratio >= 0.8) return isSk ? '🔥 Tsssss! Pozor, ide vybuchnúť!' : '🔥 Hiss! About to explode!';
    if (ratio >= 0.5) return isSk ? '😬 Creeper syčí! Dávaj pozor!' : '😬 Creeper is hissing!';
    if (ratio > 0) return isSk ? '👀 Creeper sa prebúdza...' : '👀 Creeper is waking up...';
    return isSk ? '😌 Creeper spí – zatiaľ bezpečné!' : '😌 Creeper is calm – safe!';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final isSk = context.watch<LanguageProvider>().languageCode == 'sk';
    final user = context.watch<AuthProvider>().currentUser;
    final profileGradient = AppColors.getThemeGradientByIndex(
      user?.themeIndex,
      displayName: user?.displayName,
      avatarUrl: user?.avatarUrl,
    );
    final profileColor = AppColors.getThemeColorByIndex(
      user?.themeIndex,
      displayName: user?.displayName,
      avatarUrl: user?.avatarUrl,
    );

    if (widget.quest.words.isEmpty) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
        appBar: AppBar(title: Text(widget.quest.title)),
        body: Center(
          child: Text(
            isSk ? 'Táto Creeper výzva nemá žiadne slovíčka.' : 'This Creeper quest has no words.',
            style: TextStyle(color: isDark ? Colors.white70 : AppColors.textDark),
          ),
        ),
      );
    }

    final dangerRatio = (_totalMistakes / max(1, widget.quest.maxMistakes)).clamp(0.0, 1.0);
    final bgColor = isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(decoration: BoxDecoration(gradient: profileGradient)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.quest.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${isSk ? 'Slovo' : 'Word'} ${_currentWordIndex + 1} / ${widget.quest.words.length}  •  🪙 +${widget.quest.rewardPoints} b. / 💥 -${widget.quest.penaltyPoints} b.',
              style: const TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: isSk ? 'Začať odznova' : 'Restart',
            onPressed: _restartGame,
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: _isQuestFinished
                ? _buildSummaryView(
                    won: true,
                    isDark: isDark,
                    isSk: isSk,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    subTextColor: subTextColor,
                    profileColor: profileColor,
                  )
                : _hasExploded
                    ? _buildSummaryView(
                        won: false,
                        isDark: isDark,
                        isSk: isSk,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        profileColor: profileColor,
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: (_currentWordIndex + (_isWordSolved ? 1 : 0)) / widget.quest.words.length,
                                minHeight: 8,
                                backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(profileColor),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Full-body Standing Creeper + TNT Fuse card
                            AnimatedBuilder(
                              animation: Listenable.merge([_shakeController, _pulseController]),
                              builder: (context, child) {
                                final dx = sin(_shakeController.value * pi * 6) * 8 * (1 - _shakeController.value);
                                final isJustHit = _shakeController.isAnimating && _shakeController.value < 0.6;
                                final double flashStrength = isJustHit
                                    ? 0.85
                                    : (dangerRatio >= 0.7
                                        ? (_pulseController.value > 0.45 ? 0.95 : 0.15)
                                        : (dangerRatio >= 0.3
                                            ? (_pulseController.value > 0.65 ? 0.55 : 0.0)
                                            : 0.0));
                                final bobY = -sin(_pulseController.value * pi) * (2.5 + dangerRatio * 3.0);
                                final swellScale = 1.0 + (dangerRatio * 0.10) + (flashStrength * 0.05);

                                return Transform.translate(
                                  offset: Offset(dx, 0),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: flashStrength > 0.7
                                          ? Colors.red.withOpacity(isDark ? 0.25 : 0.14)
                                          : cardColor,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: dangerRatio >= 0.7
                                            ? Colors.redAccent
                                            : (dangerRatio >= 0.3 ? Colors.orange : borderColor),
                                        width: dangerRatio >= 0.3 ? 1.5 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        // Full-Body Standing Minecraft Creeper
                                        Transform.translate(
                                          offset: Offset(0, bobY),
                                          child: Transform.scale(
                                            scale: swellScale,
                                            child: SizedBox(
                                              width: 68,
                                              height: 112,
                                              child: CustomPaint(
                                                painter: _CreeperBodyPainter(
                                                  dangerRatio: dangerRatio,
                                                  flashStrength: flashStrength,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _getCreeperMoodLabel(isSk),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: dangerRatio >= 0.7 ? Colors.redAccent : textColor,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  Text(
                                                    '💣 $_totalMistakes / ${widget.quest.maxMistakes}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w900,
                                                      color: dangerRatio >= 0.7 ? Colors.redAccent : subTextColor,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Row(
                                                      children: List.generate(widget.quest.maxMistakes, (i) {
                                                        final isLit = i < _totalMistakes;
                                                        return Expanded(
                                                          child: Container(
                                                            height: 9,
                                                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                                            decoration: BoxDecoration(
                                                              color: isLit
                                                                  ? (i >= widget.quest.maxMistakes - 3
                                                                      ? Colors.redAccent
                                                                      : Colors.orange)
                                                                  : (isDark ? Colors.white12 : Colors.grey.shade200),
                                                              borderRadius: BorderRadius.circular(3),
                                                            ),
                                                          ),
                                                        );
                                                      }),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                isSk
                                                    ? 'Pri ${widget.quest.maxMistakes} chybách Creeper vybuchne!'
                                                    : 'At ${widget.quest.maxMistakes} mistakes Creeper explodes!',
                                                style: TextStyle(fontSize: 11, color: subTextColor),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),

                            // Clue Card (SVG / Emoji + Slovak word + Hint)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: borderColor),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 88,
                                    height: 88,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: _currentWord.svg != null && _currentWord.svg!.trim().startsWith('<svg')
                                        ? SvgPicture.string(_currentWord.svg!, fit: BoxFit.contain)
                                        : Center(
                                            child: Text(
                                              CreeperQuestModel.getEmojiForWord(_currentWord.word),
                                              style: const TextStyle(fontSize: 42),
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isSk ? 'PRELOŽ DO ANGLIČTINY:' : 'TRANSLATE TO ENGLISH:',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.8,
                                            color: profileColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _currentWord.translation,
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                            color: textColor,
                                          ),
                                        ),
                                        if (_currentWord.hint.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            '💡 ${_currentWord.hint}',
                                            style: TextStyle(fontSize: 12, color: subTextColor, height: 1.3),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Word Letter Slots
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 6,
                              runSpacing: 8,
                              children: _currentWord.word.toUpperCase().split('').map((ch) {
                                if (!_isLetterRequired(ch)) {
                                  return const SizedBox(width: 16);
                                }
                                final revealed = _guessedLetters.contains(ch) || _isWordSolved;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  width: _currentWord.word.length > 8 ? 34 : 42,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: revealed
                                        ? const Color(0xFF10B981).withOpacity(isDark ? 0.25 : 0.14)
                                        : cardColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: revealed ? const Color(0xFF10B981) : borderColor,
                                      width: 2,
                                    ),
                                  ),
                                  child: Text(
                                    revealed ? ch : '',
                                    style: TextStyle(
                                      fontSize: _currentWord.word.length > 8 ? 20 : 24,
                                      fontWeight: FontWeight.w900,
                                      color: revealed ? const Color(0xFF10B981) : textColor,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 18),

                            // Solved Word Banner or Keyboard
                            if (_isWordSolved)
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(isDark ? 0.18 : 0.10),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5)),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      isSk ? '🎉 Výborne! Správne slovo:' : '🎉 Awesome! Correct word:',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: subTextColor),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _currentWord.word,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF10B981),
                                        letterSpacing: 2,
                                      ),
                                    ),
                                    if (_currentWord.phonetic.isNotEmpty)
                                      Text(
                                        _currentWord.phonetic,
                                        style: TextStyle(fontSize: 14, color: subTextColor, fontStyle: FontStyle.italic),
                                      ),
                                    const SizedBox(height: 14),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: _goToNextWord,
                                        icon: Icon(
                                          _currentWordIndex + 1 < widget.quest.words.length
                                              ? Icons.arrow_forward_rounded
                                              : Icons.emoji_events_rounded,
                                        ),
                                        label: Text(
                                          _currentWordIndex + 1 < widget.quest.words.length
                                              ? (isSk ? 'Ďalšie slovo' : 'Next Word')
                                              : (isSk ? 'Dokončiť a získať body! 🪙' : 'Finish & Claim Points! 🪙'),
                                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF10B981),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              _buildKeyboard(isDark, cardColor, borderColor, textColor),
                          ],
                        ),
                      ),
          ),

          // Victory Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [Colors.green, Colors.amber, Colors.blue, Colors.purple, Colors.pink],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyboard(bool isDark, Color cardColor, Color borderColor, Color textColor) {
    final targetWord = _currentWord.word.toUpperCase();
    return Column(
      children: _keyboardRows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((letter) {
              final used = _guessedLetters.contains(letter);
              final isCorrect = used && targetWord.contains(letter);
              final isWrong = used && !isCorrect;

              Color bg = cardColor;
              Color fg = textColor;
              Color border = borderColor;

              if (isCorrect) {
                bg = const Color(0xFF10B981);
                fg = Colors.white;
                border = const Color(0xFF10B981);
              } else if (isWrong) {
                bg = Colors.redAccent.withOpacity(isDark ? 0.22 : 0.14);
                fg = Colors.redAccent.withOpacity(0.7);
                border = Colors.redAccent.withOpacity(0.35);
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: Material(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: used ? null : () => _handleLetterTap(letter),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          letter,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: fg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSummaryView({
    required bool won,
    required bool isDark,
    required bool isSk,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color subTextColor,
    required Color profileColor,
  }) {
    final accent = won ? const Color(0xFF10B981) : Colors.redAccent;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: accent.withOpacity(0.45), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: won ? 96 : 86,
                height: won ? 96 : 142,
                child: won
                    ? const Center(child: Text('🏆', style: TextStyle(fontSize: 68)))
                    : AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, _) => CustomPaint(
                          painter: _CreeperBodyPainter(
                            dangerRatio: 1.0,
                            flashStrength: _pulseController.value > 0.5 ? 0.9 : 0.2,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              Text(
                won
                    ? (isSk ? 'Skvelá práca! Creeper nevybuchol! 🎉' : 'Great job! Creeper stayed calm! 🎉')
                    : (isSk ? 'BOOM! Creeper vybuchol! 💥' : 'BOOM! Creeper exploded! 💥'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor),
              ),
              const SizedBox(height: 8),
              Text(
                won
                    ? (isSk
                        ? 'Zvládol/a si všetkých ${widget.quest.words.length} slovíčok s $_totalMistakes chybami.'
                        : 'You completed all ${widget.quest.words.length} words with $_totalMistakes mistakes.')
                    : (isSk
                        ? 'Nazbieral/a si $_totalMistakes z ${widget.quest.maxMistakes} chýb. Skús to znova a zachráň body!'
                        : 'You hit $_totalMistakes/${widget.quest.maxMistakes} mistakes. Try again!'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: subTextColor),
              ),
              const SizedBox(height: 18),
              if (_isSavingResult)
                CircularProgressIndicator(color: accent)
              else if (_attemptResult != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accent.withOpacity(0.4)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _attemptResult!.pointsDelta > 0
                            ? '🪙 +${_attemptResult!.pointsDelta} ${isSk ? 'nových bodov pripísaných!' : 'new points earned!'}'
                            : (_attemptResult!.pointsDelta < 0
                                ? '💥 ${_attemptResult!.pointsDelta} ${isSk ? 'bodov (výbuch Creepera)' : 'points (explosion)'}'
                                : (_attemptResult!.wasAlreadyMaxed
                                    ? (isSk ? '✅ Plný počet už máš – voľný tréning bez postihu!' : '✅ Max points reached – free practice!')
                                    : (isSk
                                        ? 'ℹ️ Nezlepšil/a si svoje maximum (${_attemptResult!.newEarned}/${_attemptResult!.maxPoints} b.)'
                                        : 'ℹ️ Best remains ${_attemptResult!.newEarned}/${_attemptResult!.maxPoints} pts'))),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accent),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _attemptResult!.remainingPoints > 0
                            ? (isSk
                                ? 'Spolu získané: ${_attemptResult!.newEarned} / ${_attemptResult!.maxPoints} b. (ešte môžeš získať +${_attemptResult!.remainingPoints} b.)'
                                : 'Total earned: ${_attemptResult!.newEarned} / ${_attemptResult!.maxPoints} pts (+${_attemptResult!.remainingPoints} left)')
                            : (isSk
                                ? 'Spolu získané: ${_attemptResult!.newEarned} / ${_attemptResult!.maxPoints} b. 🎉'
                                : 'Total earned: ${_attemptResult!.newEarned} / ${_attemptResult!.maxPoints} pts 🎉'),
                        style: TextStyle(fontSize: 12, color: subTextColor, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _restartGame,
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(isSk ? 'Hrať znova' : 'Play Again'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textColor,
                        side: BorderSide(color: borderColor),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(isSk ? 'Hotovo' : 'Done'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: profileColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
}

/// Full-body standing Minecraft pixel-art Creeper with blocky head, torso, 4 feet, shadow, and fuse flashing
class _CreeperBodyPainter extends CustomPainter {
  final double dangerRatio;
  final double flashStrength;

  _CreeperBodyPainter({
    required this.dangerRatio,
    required this.flashStrength,
  });

  Color _pixelColor(int x, int y, Color base, Color dark, Color light) {
    final hash = (x * 17 + y * 31) % 7;
    if (hash == 0 || hash == 3) return dark;
    if (hash == 2 || hash == 5) return light;
    return base;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Grid proportions: 10 wide x 17 tall (head 8x8, torso 6x6, feet 8x3 + shadow)
    final unit = min(size.width / 10.0, size.height / 17.5);
    final ox = (size.width - unit * 10.0) / 2.0;
    final oy = (size.height - unit * 17.0) / 2.0;

    final rawBase = Color.lerp(const Color(0xFF4ADE80), const Color(0xFFEF4444), dangerRatio * 0.72)!;
    final rawDark = Color.lerp(const Color(0xFF16A34A), const Color(0xFFB91C1C), dangerRatio * 0.78)!;
    final rawLight = Color.lerp(const Color(0xFF86EFAC), const Color(0xFFFCA5A5), dangerRatio * 0.65)!;

    final base = Color.lerp(rawBase, Colors.white, flashStrength)!;
    final dark = Color.lerp(rawDark, const Color(0xFFFEE2E2), flashStrength * 0.9)!;
    final light = Color.lerp(rawLight, Colors.white, flashStrength)!;
    final faceBlack = const Color(0xFF0F172A);
    final outlinePaint = Paint()
      ..color = Colors.black.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // 1. Ground shadow under feet
    canvas.drawOval(
      Rect.fromLTWH(ox + unit * 0.8, oy + unit * 16.0, unit * 8.4, unit * 1.3),
      Paint()..color = Colors.black.withOpacity(0.22),
    );

    // 2. Feet (2 front blocky legs, 8 wide total, 3 tall: x=1..8, y=13..15)
    for (int y = 0; y < 3; y++) {
      for (int x = 0; x < 8; x++) {
        if (x == 3 || x == 4) continue; // gap between left and right legs
        final px = ox + (1 + x) * unit;
        final py = oy + (13.5 + y) * unit;
        final isToe = y == 2 && (x == 0 || x == 2 || x == 5 || x == 7);
        final c = isToe ? faceBlack : _pixelColor(x, y + 14, base, dark, light);
        canvas.drawRect(Rect.fromLTWH(px, py, unit + 0.4, unit + 0.4), Paint()..color = c);
      }
    }
    canvas.drawRect(Rect.fromLTWH(ox + unit, oy + unit * 13.5, unit * 3, unit * 3), outlinePaint);
    canvas.drawRect(Rect.fromLTWH(ox + unit * 6, oy + unit * 13.5, unit * 3, unit * 3), outlinePaint);

    // 3. Torso (6 wide x 6 tall: x=2..7, y=7.5..13.5)
    for (int y = 0; y < 6; y++) {
      for (int x = 0; x < 6; x++) {
        final px = ox + (2 + x) * unit;
        final py = oy + (7.5 + y) * unit;
        var c = _pixelColor(x + 2, y + 8, base, dark, light);
        if (x == 5) {
          c = Color.lerp(c, Colors.black, 0.14)!; // subtle 3D right shading
        }
        canvas.drawRect(Rect.fromLTWH(px, py, unit + 0.4, unit + 0.4), Paint()..color = c);
      }
    }
    canvas.drawRect(Rect.fromLTWH(ox + unit * 2, oy + unit * 7.5, unit * 6, unit * 6), outlinePaint);

    // 4. Head (8 wide x 7.5 tall: x=1..8, y=0..7.5)
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 8; x++) {
        final px = ox + (1 + x) * unit;
        final py = oy + y * (unit * 0.94);
        var c = _pixelColor(x, y, base, dark, light);
        if (x == 7) {
          c = Color.lerp(c, Colors.black, 0.12)!;
        }

        final isLeftEye = (x == 1 || x == 2) && (y == 2 || y == 3);
        final isRightEye = (x == 5 || x == 6) && (y == 2 || y == 3);
        final isNose = (x == 3 || x == 4) && (y == 4 || y == 5);
        final isMouth = ((x == 2 || x == 5) && (y == 5 || y == 6 || y == 7)) ||
            ((x == 3 || x == 4) && y == 6);

        if (isLeftEye || isRightEye || isNose || isMouth) {
          c = faceBlack;
        }
        canvas.drawRect(Rect.fromLTWH(px, py, unit + 0.4, unit * 0.94 + 0.4), Paint()..color = c);
      }
    }
    canvas.drawRect(Rect.fromLTWH(ox + unit, oy, unit * 8, unit * 7.52), outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _CreeperBodyPainter oldDelegate) {
    return oldDelegate.dangerRatio != dangerRatio || oldDelegate.flashStrength != flashStrength;
  }
}
