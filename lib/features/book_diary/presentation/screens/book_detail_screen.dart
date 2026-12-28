import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/book_entity.dart';
import '../providers/book_diary_provider.dart';

class BookDetailScreen extends StatefulWidget {
  final String bookId;
  final BookEntity initialBook;
  final bool isParentView;
  final String readerName;

  const BookDetailScreen({
    super.key,
    required this.bookId,
    required this.initialBook,
    required this.isParentView,
    required this.readerName,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  Future<void> _showAddReadingLogSheet(BookEntity book, bool isDark, bool isSk, Color accentColor) async {
    final pagesController = TextEditingController();
    final minutesController = TextEditingController();
    final toPageController = TextEditingController(
      text: book.currentPage > 0 ? '${book.currentPage}' : '',
    );
    final summaryController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final fieldFill = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade300;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: isDark ? Border(top: BorderSide(color: borderColor)) : null,
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).padding.bottom + 20),
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white24 : Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isSk ? '📖 Zapísať dnešné čítanie' : '📖 Log Today\'s Reading',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: textColor),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.title,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: subTextColor),
                          ),
                          if (book.summaryRequested && (book.summaryRequestPrompt?.isNotEmpty ?? false)) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(isDark ? 0.18 : 0.10),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.orange.withOpacity(0.45)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('📝 ', style: TextStyle(fontSize: 16)),
                                  Expanded(
                                    child: Text(
                                      '${isSk ? 'Prosba od rodiča:' : 'Parent request:'} ${book.summaryRequestPrompt}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: pagesController,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                  decoration: InputDecoration(
                                    labelText: isSk ? 'Prečítané strany *' : 'Pages read *',
                                    hintText: 'napr. 15',
                                    filled: true,
                                    fillColor: fieldFill,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  validator: (val) {
                                    final n = int.tryParse((val ?? '').trim());
                                    if (n == null || n <= 0) {
                                      return isSk ? 'Zadaj počet strán' : 'Enter pages';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: minutesController,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                  decoration: InputDecoration(
                                    labelText: isSk ? 'Minúty (volit.)' : 'Minutes (opt.)',
                                    hintText: 'napr. 20',
                                    filled: true,
                                    fillColor: fieldFill,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: toPageController,
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: textColor),
                            decoration: InputDecoration(
                              labelText: isSk
                                  ? 'Po ktorú stranu si sa dostal/a? (voliteľné)'
                                  : 'Current page reached (optional)',
                              hintText: book.totalPages > 0 ? 'z ${book.totalPages} strán' : 'napr. 48',
                              filled: true,
                              fillColor: fieldFill,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: summaryController,
                            maxLines: 6,
                            minLines: 4,
                            style: TextStyle(color: textColor, fontSize: 15, height: 1.45),
                            decoration: InputDecoration(
                              labelText: book.summaryRequested
                                  ? (isSk ? 'O čom si dnes čítal/a? (povinné – vyžiadané rodičom) *' : 'What was it about? (required) *')
                                  : (isSk ? 'O čom to bolo? (napíš na klávesnici)' : 'What was it about?'),
                              hintText: isSk
                                  ? 'Napíš vlastnými slovami, čo sa v knižke stalo, aké postavy tam boli alebo čo ťa zaujalo...'
                                  : 'Write in your own words what happened in the book today...',
                              alignLabelWithHint: true,
                              filled: true,
                              fillColor: fieldFill,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            validator: (val) {
                              if (book.summaryRequested && (val == null || val.trim().length < 5)) {
                                return isSk
                                    ? 'Rodič prosí o krátky obsah – napíš prosím aspoň jednu vetu.'
                                    : 'Parent requested a summary – please write at least a sentence.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) return;
                                    setModalState(() => isSaving = true);
                                    try {
                                      final pages = int.parse(pagesController.text.trim());
                                      final minutes = int.tryParse(minutesController.text.trim()) ?? 0;
                                      final toPage = int.tryParse(toPageController.text.trim());
                                      final summary = summaryController.text.trim();

                                      await Provider.of<BookDiaryProvider>(context, listen: false).addReadingLog(
                                        book: book,
                                        pagesRead: pages,
                                        minutesRead: minutes,
                                        toPage: toPage,
                                        summary: summary,
                                      );

                                      // Notify parent if child has a parentId
                                      final currentUser = Provider.of<AuthProvider>(context, listen: false).currentUser;
                                      if (currentUser != null && !currentUser.isParent && currentUser.parentId != null) {
                                        await Provider.of<NotificationService>(context, listen: false).triggerNotification(
                                          title: '📖 ${currentUser.displayName} zapísal/a čítanie',
                                          body: '${book.title}: +$pages strán${summary.isNotEmpty ? ' (pridaný obsah)' : ''}',
                                          recipientId: currentUser.parentId!,
                                        );
                                      }

                                      if (modalCtx.mounted) Navigator.of(modalCtx).pop();
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isSk
                                                  ? '✅ Dnešné čítanie (+$pages strán) bolo uložené!'
                                                  : '✅ Reading log (+$pages pages) saved!',
                                            ),
                                            backgroundColor: const Color(0xFF10B981),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (modalCtx.mounted) setModalState(() => isSaving = false);
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Chyba: $e'), backgroundColor: Colors.redAccent),
                                        );
                                      }
                                    }
                                  },
                            icon: isSaving
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.check_rounded),
                            label: Text(
                              isSk ? 'Uložiť dnešné čítanie' : 'Save Today\'s Reading',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    pagesController.dispose();
    minutesController.dispose();
    toPageController.dispose();
    summaryController.dispose();
  }

  Future<void> _showRequestSummaryDialog(BookEntity book, bool isDark, bool isSk, Color accentColor) async {
    final promptController = TextEditingController(
      text: book.summaryRequestPrompt ?? 'Napíš mi prosím 3–5 viet o tom, čo si dnes čítal/a.',
    );
    final bgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    await showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
          ),
          title: Row(
            children: [
              const Text('📝 ', style: TextStyle(fontSize: 22)),
              Expanded(
                child: Text(
                  isSk ? 'Vyžiadať obsah od dieťaťa' : 'Request Reading Summary',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: textColor),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isSk
                    ? 'Dieťaťu sa na tablete pri knižke „${book.title}“ zobrazí výzva napísať obsah toho, čo prečítalo.'
                    : 'The child will see a request to write a summary for "${book.title}".',
                style: TextStyle(fontSize: 13, color: subTextColor),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: promptController,
                maxLines: 3,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: isSk ? 'Otázka / pokyn pre dieťa' : 'Prompt for child',
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text(isSk ? 'Zrušiť' : 'Cancel', style: TextStyle(color: subTextColor)),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final prompt = promptController.text.trim();
                Navigator.of(dialogCtx).pop();
                await Provider.of<BookDiaryProvider>(context, listen: false).requestSummary(
                  book: book,
                  prompt: prompt,
                );
                await Provider.of<NotificationService>(context, listen: false).triggerNotification(
                  title: '📝 Prosba o obsah z čítania',
                  body: '${book.title}: ${prompt.isNotEmpty ? prompt : 'Napíš prosím, o čom si dnes čítal/a.'}',
                  recipientId: book.childId,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isSk ? '📝 Výzva na napísanie obsahu bola odoslaná!' : '📝 Summary request sent!'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.send_rounded, size: 16),
              label: Text(isSk ? 'Odoslať výzvu' : 'Send Request'),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        );
      },
    );

    promptController.dispose();
  }

  String _formatDateLabel(String ymd) {
    final parts = ymd.split('-');
    if (parts.length == 3) {
      return '${parts[2]}.${parts[1]}.${parts[0]}';
    }
    return ymd;
  }

  @override
  Widget build(BuildContext context) {
    final diaryProvider = context.watch<BookDiaryProvider>();
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final isSk = context.watch<LanguageProvider>().languageCode == 'sk';
    final currentUser = context.watch<AuthProvider>().currentUser;

    // Live book from stream (falls back to initialBook)
    BookEntity book = widget.initialBook;
    for (final b in diaryProvider.books) {
      if (b.id == widget.bookId) {
        book = b;
        break;
      }
    }

    final profileGradient = AppColors.getThemeGradientByIndex(
      currentUser?.themeIndex,
      displayName: currentUser?.displayName,
      avatarUrl: currentUser?.avatarUrl,
    );
    final profileColor = AppColors.getThemeColorByIndex(
      currentUser?.themeIndex,
      displayName: currentUser?.displayName,
      avatarUrl: currentUser?.avatarUrl,
    );

    final bgColor = isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    final sortedLogs = List<ReadingLogEntry>.from(book.readingLogs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final progress = (book.totalPages > 0)
        ? (book.currentPage / book.totalPages).clamp(0.0, 1.0)
        : null;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(decoration: BoxDecoration(gradient: profileGradient)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              book.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${book.author} • ${widget.readerName}',
              style: const TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: book.isFinished
                ? (isSk ? 'Označiť ako rozčítané' : 'Mark as reading')
                : (isSk ? 'Označiť ako dočítané' : 'Mark as finished'),
            icon: Icon(
              book.isFinished ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
            ),
            onPressed: () => diaryProvider.toggleBookFinished(book),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 24),
          children: [
            // 1. Summary Request Banner (if active)
            if (book.summaryRequested)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.orange.withOpacity(0.55), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('📝', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.isParentView
                                ? (isSk ? 'Čaká na obsah od dieťaťa' : 'Waiting for child\'s summary')
                                : (isSk ? 'Rodič prosí o obsah z čítania!' : 'Parent requested a reading summary!'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
                            ),
                          ),
                        ),
                        if (widget.isParentView)
                          TextButton(
                            onPressed: () => diaryProvider.clearSummaryRequest(book),
                            child: Text(isSk ? 'Zrušiť' : 'Cancel', style: const TextStyle(color: Colors.orange)),
                          ),
                      ],
                    ),
                    if (book.summaryRequestPrompt != null && book.summaryRequestPrompt!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        book.summaryRequestPrompt!,
                        style: TextStyle(fontSize: 13, color: textColor, height: 1.4),
                      ),
                    ],
                    if (!widget.isParentView) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _showAddReadingLogSheet(book, isDark, isSk, Colors.orange.shade700),
                          icon: const Icon(Icons.edit_note_rounded),
                          label: Text(
                            isSk ? 'Napísať obsah teraz ✍️' : 'Write Summary Now ✍️',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            // 2. Reading Progress & Stats Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _statPill(
                        '📅 ${isSk ? 'Dnes' : 'Today'}',
                        '${book.todayPagesRead} ${isSk ? 'str.' : 'p.'}',
                        const Color(0xFF10B981),
                        isDark,
                      ),
                      const SizedBox(width: 8),
                      _statPill(
                        '📚 ${isSk ? 'Spolu' : 'Total'}',
                        book.totalPages > 0
                            ? '${book.currentPage}/${book.totalPages}'
                            : '${book.totalPagesLogged} ${isSk ? 'str.' : 'p.'}',
                        profileColor,
                        isDark,
                      ),
                      const SizedBox(width: 8),
                      _statPill(
                        '✍️ ${isSk ? 'Zápisy' : 'Logs'}',
                        '${book.readingLogs.length}',
                        Colors.purpleAccent,
                        isDark,
                      ),
                    ],
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          book.isFinished
                              ? (isSk ? '✅ Knižka dočítaná!' : '✅ Book finished!')
                              : (isSk ? 'Postup v knižke' : 'Reading progress'),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: subTextColor),
                        ),
                        Text(
                          '${(progress * 100).round()} %',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: profileColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          book.isFinished ? const Color(0xFF10B981) : profileColor,
                        ),
                      ),
                    ),
                  ],
                  if (book.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      isSk ? 'Celkový popis / poznámka ku knihe:' : 'General book notes:',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: subTextColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.notes,
                      style: TextStyle(fontSize: 13, color: textColor, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. Action button (Parent: Request Summary | Child: Log Today's Reading)
            if (widget.isParentView)
              ElevatedButton.icon(
                onPressed: () => _showRequestSummaryDialog(book, isDark, isSk, profileColor),
                icon: const Icon(Icons.rate_review_rounded),
                label: Text(
                  isSk ? '📝 Vyžiadať od dieťaťa obsah čítania' : '📝 Request Reading Summary from Child',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: profileColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: () => _showAddReadingLogSheet(book, isDark, isSk, profileColor),
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  isSk ? '📖 Zapísať dnešné čítanie & o čom to bolo' : '📖 Log Today\'s Reading & Summary',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: profileColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            const SizedBox(height: 20),

            // 4. Daily Reading Logs Timeline
            Text(
              isSk ? '🗓️ Denné záznamy čítania (${sortedLogs.length})' : '🗓️ Daily Reading Logs (${sortedLogs.length})',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: textColor),
            ),
            const SizedBox(height: 10),

            if (sortedLogs.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    const Text('✍️', style: TextStyle(fontSize: 36)),
                    const SizedBox(height: 8),
                    Text(
                      widget.isParentView
                          ? (isSk ? 'Dieťa ešte nezapísalo žiadne denné čítanie k tejto knižke.' : 'No daily reading logs yet.')
                          : (isSk ? 'Zatiaľ žiadne denné záznamy. Klikni hore a zapíš, koľko si dnes prečítal/a!' : 'No daily logs yet. Tap above to log your reading!'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: subTextColor),
                    ),
                  ],
                ),
              )
            else
              ...sortedLogs.map((log) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: log.wasRequestedByParent
                          ? Colors.orange.withOpacity(0.45)
                          : borderColor,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: profileColor.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '📅 ${_formatDateLabel(log.date)}',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: profileColor),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '+${log.pagesRead} ${isSk ? 'str.' : 'p.'}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF10B981)),
                            ),
                          ),
                          if (log.minutesRead > 0) ...[
                            const SizedBox(width: 6),
                            Text(
                              '⏱️ ${log.minutesRead} min',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: subTextColor),
                            ),
                          ],
                          if (log.toPage != null) ...[
                            const Spacer(),
                            Text(
                              '${isSk ? 'po str.' : 'p.'} ${log.toPage}',
                              style: TextStyle(fontSize: 11, color: subTextColor, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                      if (log.summary.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (log.wasRequestedByParent)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    isSk ? '📝 Odpoveď na vyžiadaný obsah:' : '📝 Requested summary:',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isDark ? Colors.orange.shade300 : Colors.orange.shade800,
                                    ),
                                  ),
                                ),
                              Text(
                                log.summary,
                                style: TextStyle(fontSize: 14, color: textColor, height: 1.45),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _statPill(String label, String value, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.16 : 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }
}
