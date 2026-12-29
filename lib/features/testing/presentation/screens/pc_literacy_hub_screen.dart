import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:confetti/confetti.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/pc_literacy_data.dart';
import '../../data/services/learning_progress_service.dart';

class PcLiteracyHubScreen extends StatefulWidget {
  const PcLiteracyHubScreen({super.key});

  @override
  State<PcLiteracyHubScreen> createState() => _PcLiteracyHubScreenState();
}

class _PcLiteracyHubScreenState extends State<PcLiteracyHubScreen> {
  Map<String, int> _earnedPoints = {};
  bool _isLoadingProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProgress());
  }

  Future<void> _loadProgress() async {
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    if (user == null || user.isParent) return;
    final familyId = user.familyId ?? user.parentId ?? user.uid;
    if (mounted) setState(() => _isLoadingProgress = true);
    final map = await LearningProgressService.loadEarnedPointsForChild(
      familyId: familyId,
      childId: user.uid,
    );
    if (mounted) {
      setState(() {
        _earnedPoints = map;
        _isLoadingProgress = false;
      });
    }
  }

  Future<void> _resetSingleModule(PcLiteracyModule module) async {
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    if (user == null) return;
    final familyId = user.familyId ?? user.uid;
    await LearningProgressService.resetModuleProgress(
      familyId: familyId,
      moduleId: module.id,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🔄 Body modulu „${module.title}“ boli resetované pre deti.'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    }
  }

  Future<void> _resetAllPcModules() async {
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    if (user == null) return;
    final familyId = user.familyId ?? user.uid;
    await LearningProgressService.resetAllProgressForFamily(
      familyId: familyId,
      moduleType: 'pc',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔄 Všetky PC testy boli resetované – deti za ne môžu znova zbierať body.'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final user = context.watch<AuthProvider>().currentUser;
    final isParent = user?.isParent ?? false;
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

    final bgColor = isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    final quizModules = PcLiteracyData.modules.where((m) => m.category != 'typing').toList();
    final typingModules = PcLiteracyData.modules.where((m) => m.category == 'typing').toList();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(decoration: BoxDecoration(gradient: profileGradient)),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '💻 PC Školička',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
            ),
            Text(
              'Testy práce s počítačom, bezpečnosť & klávesnica',
              style: TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          if (isParent)
            IconButton(
              icon: const Icon(Icons.restart_alt_rounded, color: Colors.white),
              tooltip: 'Resetovať body všetkých PC modulov',
              onPressed: _resetAllPcModules,
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoadingProgress
            ? Center(child: CircularProgressIndicator(color: profileColor))
            : ListView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 24),
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: profileColor.withOpacity(isDark ? 0.14 : 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: profileColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      isParent
                          ? '💡 Každý modul má maximálny limit bodov. Deti môžu pri oprave získať len chýbajúce body a potom trénovať zadarmo, kým modul neresetuješ.'
                          : '💡 Za každý test môžeš získať plný počet bodov. Ak získaš menej, nabudúce si vieš doplniť chýbajúce body a potom trénovať zadarmo bez postihu!',
                      style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.w600, height: 1.35),
                    ),
                  ),
                  Text(
                    '🧠 Kvízy: Práca s počítačom a bezpečnosť',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: textColor),
                  ),
                  const SizedBox(height: 10),
                  ...quizModules.map((m) => _buildModuleCard(
                        context: context,
                        module: m,
                        earned: _earnedPoints[m.id] ?? 0,
                        isParent: isParent,
                        isDark: isDark,
                        cardBg: cardBg,
                        borderColor: borderColor,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        accentColor: profileColor,
                      )),
                  const SizedBox(height: 18),
                  Text(
                    '⌨️ Tréning písania na klávesnici (Pre tablety s klávesnicou)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: textColor),
                  ),
                  const SizedBox(height: 10),
                  ...typingModules.map((m) => _buildModuleCard(
                        context: context,
                        module: m,
                        earned: _earnedPoints[m.id] ?? 0,
                        isParent: isParent,
                        isDark: isDark,
                        cardBg: cardBg,
                        borderColor: borderColor,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        accentColor: const Color(0xFF10B981),
                      )),
                ],
              ),
      ),
    );
  }

  Widget _buildModuleCard({
    required BuildContext context,
    required PcLiteracyModule module,
    required int earned,
    required bool isParent,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color textColor,
    required Color subTextColor,
    required Color accentColor,
  }) {
    final isMaxed = !isParent && earned >= module.rewardPoints;
    final badgeText = isParent
        ? '🪙 max ${module.rewardPoints} b.'
        : (isMaxed
            ? '✅ ${module.rewardPoints}/${module.rewardPoints} b.'
            : (earned > 0
                ? '🪙 $earned/${module.rewardPoints} b.'
                : '🪙 +${module.rewardPoints} b.'));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMaxed ? const Color(0xFF10B981).withOpacity(0.55) : borderColor,
          width: isMaxed ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => module.category == 'typing'
                  ? PcTypingTrainerScreen(module: module)
                  : PcQuizScreen(module: module),
            ),
          );
          await _loadProgress();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(module.emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.title,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: textColor),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isMaxed ? 'Voľný tréning (plný počet bodov získaný)' : module.subtitle,
                      style: TextStyle(fontSize: 12, color: isMaxed ? const Color(0xFF10B981) : subTextColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                ),
              ),
              if (isParent) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Resetovať body tohto modulu',
                  icon: const Icon(Icons.restart_alt_rounded, size: 20, color: Colors.orange),
                  onPressed: () => _resetSingleModule(module),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PcQuizScreen extends StatefulWidget {
  final PcLiteracyModule module;

  const PcQuizScreen({super.key, required this.module});

  @override
  State<PcQuizScreen> createState() => _PcQuizScreenState();
}

class _PcQuizScreenState extends State<PcQuizScreen> {
  int _index = 0;
  int _correctCount = 0;
  int? _selectedOption;
  bool _isFinished = false;
  LearningAttemptResult? _attemptResult;
  late ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _selectOption(int idx) {
    if (_selectedOption != null) return;
    final q = widget.module.questions[_index];
    final isCorrect = idx == q.correctIndex;
    if (isCorrect) {
      HapticFeedback.lightImpact();
      _correctCount++;
    } else {
      HapticFeedback.heavyImpact();
    }
    setState(() => _selectedOption = idx);
  }

  Future<void> _nextQuestion() async {
    if (_index + 1 < widget.module.questions.length) {
      setState(() {
        _index++;
        _selectedOption = null;
      });
    } else {
      final totalQ = widget.module.questions.length;
      final attemptPoints = totalQ == 0
          ? 0
          : ((_correctCount / totalQ) * widget.module.rewardPoints).round();

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.currentUser;
      LearningAttemptResult? result;

      if (user != null && !user.isParent) {
        final familyId = user.familyId ?? user.parentId ?? user.uid;
        result = await LearningProgressService.recordAttempt(
          familyId: familyId,
          childId: user.uid,
          moduleId: widget.module.id,
          moduleType: 'pc',
          attemptPoints: attemptPoints,
          maxPoints: widget.module.rewardPoints,
          authProvider: authProvider,
        );
      }

      if (attemptPoints > 0) {
        _confetti.play();
      }
      if (mounted) {
        setState(() {
          _attemptResult = result;
          _isFinished = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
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

    final bgColor = isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    final q = widget.module.questions[_index];
    final isAnswered = _selectedOption != null;
    final isRight = _selectedOption == q.correctIndex;
    final res = _attemptResult;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(decoration: BoxDecoration(gradient: profileGradient)),
        title: Text(
          widget.module.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: _isFinished
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: const Color(0xFF10B981).withOpacity(0.5),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _correctCount == widget.module.questions.length ? '🏆' : '🌟',
                              style: const TextStyle(fontSize: 64),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _correctCount == widget.module.questions.length
                                  ? 'Perfektné! 100 % správne!'
                                  : 'Test dokončený!',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Správne odpovede: $_correctCount z ${widget.module.questions.length}',
                              style: TextStyle(fontSize: 15, color: subTextColor, fontWeight: FontWeight.w700),
                            ),
                            if (res != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFF10B981).withOpacity(0.35)),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      res.pointsDelta > 0
                                          ? '🪙 Pripísané nové body: +${res.pointsDelta} b.'
                                          : (res.wasAlreadyMaxed
                                              ? '✅ Plný počet už máš – voľný tréning bez postihu'
                                              : 'ℹ️ Nezlepšil/a si svoje maximum (${res.newEarned}/${res.maxPoints} b.)'),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF10B981),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      res.remainingPoints > 0
                                          ? 'Celkovo získané: ${res.newEarned} / ${res.maxPoints} b. (ešte môžeš získať +${res.remainingPoints} b.)'
                                          : 'Celkovo získané: ${res.newEarned} / ${res.maxPoints} b. 🎉',
                                      style: TextStyle(fontSize: 12, color: subTextColor, fontWeight: FontWeight.w600),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: profileColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                child: const Text('Späť do PC Školičky', style: TextStyle(fontWeight: FontWeight.w900)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Otázka ${_index + 1} z ${widget.module.questions.length}',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: subTextColor),
                            ),
                            Text(
                              'Správne: $_correctCount',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF10B981)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: (_index + 1) / widget.module.questions.length,
                            minHeight: 8,
                            backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation<Color>(profileColor),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            q.question,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor, height: 1.35),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...q.options.asMap().entries.map((entry) {
                          final optIdx = entry.key;
                          final optText = entry.value;
                          Color bg = cardBg;
                          Color bdr = borderColor;
                          if (isAnswered) {
                            if (optIdx == q.correctIndex) {
                              bg = const Color(0xFF10B981).withOpacity(isDark ? 0.25 : 0.14);
                              bdr = const Color(0xFF10B981);
                            } else if (optIdx == _selectedOption) {
                              bg = Colors.redAccent.withOpacity(isDark ? 0.25 : 0.14);
                              bdr = Colors.redAccent;
                            }
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: bg,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: isAnswered ? null : () => _selectOption(optIdx),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: bdr, width: isAnswered && bdr != borderColor ? 2 : 1),
                                  ),
                                  child: Text(
                                    optText,
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: textColor),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        if (isAnswered) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: (isRight ? const Color(0xFF10B981) : Colors.orange).withOpacity(isDark ? 0.18 : 0.10),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: (isRight ? const Color(0xFF10B981) : Colors.orange).withOpacity(0.5)),
                            ),
                            child: Text(
                              '${isRight ? '✅ Správne! ' : '💡 Tip: '}${q.tip}',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor, height: 1.4),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _nextQuestion,
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(
                              _index + 1 < widget.module.questions.length ? 'Ďalšia otázka' : 'Dokončiť test',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: profileColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
            ),
          ),
        ],
      ),
    );
  }
}

class PcTypingTrainerScreen extends StatefulWidget {
  final PcLiteracyModule module;

  const PcTypingTrainerScreen({super.key, required this.module});

  @override
  State<PcTypingTrainerScreen> createState() => _PcTypingTrainerScreenState();
}

class _PcTypingTrainerScreenState extends State<PcTypingTrainerScreen> {
  int _index = 0;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFinished = false;
  LearningAttemptResult? _attemptResult;
  late ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _onChanged(String val) async {
    final target = widget.module.typingPrompts[_index];
    setState(() {});
    if (val == target) {
      HapticFeedback.mediumImpact();
      if (_index + 1 < widget.module.typingPrompts.length) {
        await Future.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
        setState(() {
          _index++;
          _controller.clear();
        });
        _focusNode.requestFocus();
      } else {
        _confetti.play();
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final user = authProvider.currentUser;
        LearningAttemptResult? result;
        if (user != null && !user.isParent) {
          final familyId = user.familyId ?? user.parentId ?? user.uid;
          result = await LearningProgressService.recordAttempt(
            familyId: familyId,
            childId: user.uid,
            moduleId: widget.module.id,
            moduleType: 'pc',
            attemptPoints: widget.module.rewardPoints,
            maxPoints: widget.module.rewardPoints,
            authProvider: authProvider,
          );
        }
        if (mounted) {
          setState(() {
            _attemptResult = result;
            _isFinished = true;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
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

    final bgColor = isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    final target = widget.module.typingPrompts[_index];
    final typed = _controller.text;
    final res = _attemptResult;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(decoration: BoxDecoration(gradient: profileGradient)),
        title: Text(
          widget.module.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: _isFinished
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5), width: 1.5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('⌨️🏆', style: TextStyle(fontSize: 56)),
                            const SizedBox(height: 12),
                            Text(
                              'Výborne! Tréning klávesnice hotový!',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor),
                              textAlign: TextAlign.center,
                            ),
                            if (res != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  res.pointsDelta > 0
                                      ? '🪙 +${res.pointsDelta} bodov pripísaných!'
                                      : '✅ Plný počet (${res.maxPoints}/${res.maxPoints} b.) už máš – voľný tréning!',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: profileColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                child: const Text('Späť do PC Školičky', style: TextStyle(fontWeight: FontWeight.w900)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, MediaQuery.of(context).padding.bottom + 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Úloha ${_index + 1} z ${widget.module.typingPrompts.length}',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: subTextColor),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: (_index + 1) / widget.module.typingPrompts.length,
                            minHeight: 8,
                            backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'PREPÍŠ PRESNE NA KLÁVESNICI:',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1, color: subTextColor),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                alignment: WrapAlignment.center,
                                children: target.split('').asMap().entries.map((entry) {
                                  final i = entry.key;
                                  final ch = entry.value;
                                  Color chColor = subTextColor;
                                  Color? chBg;
                                  if (i < typed.length) {
                                    if (typed[i] == ch) {
                                      chColor = const Color(0xFF10B981);
                                      chBg = const Color(0xFF10B981).withOpacity(0.14);
                                    } else {
                                      chColor = Colors.redAccent;
                                      chBg = Colors.redAccent.withOpacity(0.18);
                                    }
                                  }
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                                    margin: const EdgeInsets.symmetric(horizontal: 1),
                                    decoration: BoxDecoration(
                                      color: chBg,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      ch == ' ' ? '␣' : ch,
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w900,
                                        fontFamily: 'monospace',
                                        color: chColor,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          autocorrect: false,
                          enableSuggestions: false,
                          onChanged: _onChanged,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor, fontFamily: 'monospace'),
                          decoration: InputDecoration(
                            hintText: 'Začni písať sem...',
                            hintStyle: TextStyle(color: subTextColor),
                            filled: true,
                            fillColor: cardBg,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide(color: profileColor, width: 2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '💡 Tip: Pozor na veľké písmená (podrž Shift) a medzery!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: subTextColor),
                        ),
                      ],
                    ),
                  ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
            ),
          ),
        ],
      ),
    );
  }
}
