import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/avatar_widget.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../providers/textbook_provider.dart';
import '../providers/test_provider.dart';
import '../providers/creeper_provider.dart';
import '../../data/models/creeper_quest_model.dart';
import '../widgets/test_creator_dialog.dart';
import '../widgets/creeper_creator_dialog.dart';
import '../widgets/photo_grading_dialog.dart';
import 'textbook_pages_screen.dart';
import 'creeper_game_screen.dart';
import 'pc_literacy_hub_screen.dart';


class ParentTestingHub extends StatefulWidget {
  final String parentId;
  final String familyId;

  const ParentTestingHub({
    super.key,
    required this.parentId,
    required this.familyId,
  });

  @override
  State<ParentTestingHub> createState() => _ParentTestingHubState();
}

class _ParentTestingHubState extends State<ParentTestingHub> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TextbookProvider>(context, listen: false).loadTextbooks(widget.familyId);
      Provider.of<TestProvider>(context, listen: false).loadTestsForParent(widget.familyId);
      Provider.of<CreeperProvider>(context, listen: false).loadQuestsForParent(widget.familyId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddTextbookDialog() {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final textbookProvider = Provider.of<TextbookProvider>(context, listen: false);
    final t = langProvider.translate;

    final titleController = TextEditingController();
    final gradeController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    String selectedSubject = 'Matematika';
    final List<String> subjects = ['Matematika', 'Slovenský jazyk', 'Anglický jazyk', 'Prvouka', 'Vlastiveda', 'Informatika'];

    String? pickedFileName;
    fp.PlatformFile? pickedFile;
    bool isUploading = false;

    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final parent = Provider.of<AuthProvider>(context, listen: false).currentUser;
    final parentColor = AppColors.getThemeColorByIndex(
      parent?.themeIndex,
      displayName: parent?.displayName,
      avatarUrl: parent?.avatarUrl,
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              scrollable: true,
              backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text(
                langProvider.languageCode == 'sk' ? 'Pridať učebnicu' : 'Add Textbook',
                style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleController,
                      enabled: !isUploading,
                      decoration: InputDecoration(
                        labelText: langProvider.languageCode == 'sk' ? 'Názov učebnice' : 'Textbook Title',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (val) => val == null || val.isEmpty
                          ? (langProvider.languageCode == 'sk' ? 'Zadajte názov' : 'Enter title')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedSubject,
                      decoration: InputDecoration(
                        labelText: langProvider.languageCode == 'sk' ? 'Predmet' : 'Subject',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: subjects.map((s) {
                        return DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: isUploading ? null : (val) {
                        selectedSubject = val!;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: gradeController,
                      keyboardType: TextInputType.number,
                      enabled: !isUploading,
                      decoration: InputDecoration(
                        labelText: langProvider.languageCode == 'sk' ? 'Ročník' : 'Grade',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return langProvider.languageCode == 'sk' ? 'Zadajte ročník' : 'Enter grade';
                        }
                        final num = int.tryParse(val);
                        if (num == null || num <= 0) {
                          return langProvider.languageCode == 'sk' ? 'Zadajte kladné číslo' : 'Enter positive number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pickedFileName ?? 
                              (langProvider.languageCode == 'sk' 
                                ? "Žiadny vybratý PDF súbor" 
                                : "No PDF file selected"),
                            style: TextStyle(
                              color: pickedFileName != null ? AppColors.textDark : Colors.grey,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: isUploading 
                              ? null 
                              : () async {
                                  try {
                                    final result = await fp.FilePicker.pickFiles(
                                      type: fp.FileType.custom,
                                      allowedExtensions: ['pdf'],
                                    );
                                    if (result != null && result.files.isNotEmpty) {
                                      setStateDialog(() {
                                        pickedFile = result.files.first;
                                        pickedFileName = pickedFile!.name;
                                      });
                                    }
                                  } catch (e) {
                                    debugPrint("Error picking file: $e");
                                  }
                                },
                          icon: const Icon(Icons.attach_file, size: 16),
                          label: Text(langProvider.languageCode == 'sk' ? "Vybrať PDF" : "Choose PDF"),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                    if (isUploading) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            langProvider.languageCode == 'sk' 
                                ? "Nahráva sa súbor učebnice... 📚" 
                                : "Uploading textbook file... 📚",
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isUploading ? null : () => Navigator.of(dialogContext).pop(),
                  child: Text(t('cancel_btn'), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  onPressed: isUploading
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            final title = titleController.text;
                            final grade = int.parse(gradeController.text);

                            setStateDialog(() {
                              isUploading = true;
                            });

                            String? fileUrl;
                            if (pickedFile != null) {
                              // Simulate file upload delay
                              await Future.delayed(const Duration(seconds: 1));
                              fileUrl = "https://firebasestorage.googleapis.com/v0/b/split-tasks/o/textbooks%2F${pickedFile!.name}?alt=media";
                            }

                            await textbookProvider.addTextbook(
                              familyId: widget.familyId,
                              title: title,
                              subject: selectedSubject,
                              grade: grade,
                              fileUrl: fileUrl,
                            );

                            if (context.mounted) {
                              Navigator.of(dialogContext).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Učebnica úspešne pridaná do archívu! 📚"),
                                  backgroundColor: AppColors.approved,
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: parentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(langProvider.languageCode == 'sk' ? "Pridať" : "Add"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showTestCreatorDialog() {
    showDialog(
      context: context,
      builder: (context) => TestCreatorDialog(
        parentId: widget.parentId,
        familyId: widget.familyId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textbookProvider = Provider.of<TextbookProvider>(context);
    final testProvider = Provider.of<TestProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final langProvider = Provider.of<LanguageProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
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

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PcLiteracyHubScreen()),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: parentColor.withOpacity(0.35)),
                  ),
                  child: Row(
                    children: [
                      const Text('💻', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PC Školička (Testy práce s PC & klávesnica)',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '7 modulov: bezpečnosť, skratky, myš, písanie so Shiftom',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: parentColor),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.3 : 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: isDark ? Colors.white70 : const Color(0xFF64748B),
                indicator: BoxDecoration(
                  gradient: parentGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: parentColor.withOpacity(0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                tabs: [
                  Tab(text: langProvider.languageCode == 'sk' ? '📚 Učebnice' : '📚 Textbooks'),
                  Tab(text: langProvider.languageCode == 'sk' ? '📊 Testy' : '📊 Tests'),
                  Tab(text: langProvider.languageCode == 'sk' ? '👾 Creeper' : '👾 Creeper'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Textbooks List
                  _buildTextbooksTab(textbookProvider, langProvider, isDark, parentColor),
                  // Tab 2: Test History List
                  _buildTestHistoryTab(testProvider, authProvider, langProvider, isDark, t, parentColor),
                  // Tab 3: Minecraft Creeper English Quests
                  _buildCreeperTab(authProvider, langProvider, isDark, parentColor),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          bottom: MediaQuery.of(context).padding.bottom + 16,
          right: 16,
          child: FloatingActionButton.extended(
            onPressed: _showTestCreatorDialog,
            backgroundColor: parentColor,
            elevation: 4,
            icon: const Icon(Icons.add_task_rounded, color: Colors.white),
            label: Text(
              langProvider.languageCode == 'sk' ? 'Vytvoriť test' : 'Create Test',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextbooksTab(TextbookProvider provider, LanguageProvider langProvider, bool isDark, Color parentColor) {
    final books = provider.textbooks;

    if (provider.isLoading) {
      return Center(child: CircularProgressIndicator(color: parentColor));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                langProvider.languageCode == 'sk' ? 'Moje učebnice' : 'My Textbooks',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              InkWell(
                onTap: _showAddTextbookDialog,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: parentColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: parentColor.withOpacity(0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 16, color: parentColor),
                      const SizedBox(width: 4),
                      Text(
                        langProvider.languageCode == 'sk' ? 'Pridať učebnicu' : 'Add Textbook',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: parentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: books.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('📚', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          langProvider.languageCode == 'sk'
                              ? 'Žiadne učebnice v archíve'
                              : 'No textbooks in archive',
                          style: TextStyle(
                            color: isDark ? Colors.white60 : const Color(0xFF64748B),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 82),
                  itemCount: books.length,
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TextbookPagesScreen(
                              textbook: book,
                              familyId: widget.familyId,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: parentColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: parentColor.withOpacity(0.35)),
                              ),
                              child: const Center(
                                child: Text('📖', style: TextStyle(fontSize: 24)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          book.title,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                      if (book.fileUrl != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.red.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text('PDF 📄', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red)),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.white.withOpacity(0.1) : const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          book.subject,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? Colors.white70 : const Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "• ${book.grade}. ročník",
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFF94A3B8)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTestHistoryTab(
    TestProvider provider,
    AuthProvider authProvider,
    LanguageProvider langProvider,
    bool isDark,
    String Function(String) t,
    Color parentColor,
  ) {
    final tests = provider.tests;

    if (provider.isLoading) {
      return Center(child: CircularProgressIndicator(color: parentColor));
    }

    if (tests.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('📝', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                langProvider.languageCode == 'sk'
                    ? 'Žiadne doterajšie testy'
                    : 'No previous tests',
                style: TextStyle(
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isDesktop = MediaQuery.of(context).size.width >= 800;

    Widget buildTestCard(dynamic test) {
      final child = authProvider.children.firstWhere(
        (c) => c.uid == test.childId,
        orElse: () => UserEntity(uid: test.childId, email: '', displayName: 'Dieťa', role: 'child'),
      );

      Color statusColor = test.status == 'completed'
          ? const Color(0xFF10B981)
          : (test.status == 'submitted' ? Colors.orange : const Color(0xFF3B82F6));

      String statusLabel = test.status == 'completed'
          ? (langProvider.languageCode == 'sk' ? 'Vyriešený' : 'Completed')
          : (test.status == 'submitted' 
              ? (langProvider.languageCode == 'sk' ? 'Na kontrolu 📷' : 'Needs Grading')
              : t('status_pending'));

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: test.status == 'submitted'
                ? Colors.orange.withOpacity(0.5)
                : (isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200),
            width: test.status == 'submitted' ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            AvatarWidget(avatarUrl: child.avatarUrl, radius: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        child.displayName,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: statusColor.withOpacity(0.35)),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    test.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "${test.subject}  •  ${test.createdAt.day}.${test.createdAt.month}.${test.createdAt.year}",
                    style: TextStyle(
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (test.status == 'submitted')
              ElevatedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => PhotoGradingDialog(
                      familyId: widget.familyId,
                      test: test,
                    ),
                  );
                },
                icon: const Icon(Icons.draw_rounded, size: 16, color: Colors.white),
                label: const Text("Opraviť ✏️", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: parentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
              )
            else if (test.status == 'completed')
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    test.grade != null ? "Známka ${test.grade}" : "${test.score}%",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: (test.grade != null && test.grade! <= 2) || (test.score ?? 0) >= 80 
                          ? const Color(0xFF10B981)
                          : ((test.grade == 3 || (test.score ?? 0) >= 50) ? Colors.amber.shade700 : Colors.red),
                    ),
                  ),
                  Text(
                    "+${test.pointsEarned} ⭐",
                    style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ],
              ),
          ],
        ),
      );
    }

    if (isDesktop && tests.isNotEmpty) {
      final leftTests = [];
      final rightTests = [];
      for (int i = 0; i < tests.length; i++) {
        if (i % 2 == 0) {
          leftTests.add(tests[i]);
        } else {
          rightTests.add(tests[i]);
        }
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 82),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: leftTests.map((t) => buildTestCard(t)).toList(),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: rightTests.map((t) => buildTestCard(t)).toList(),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 82),
      itemCount: tests.length,
      itemBuilder: (context, index) {
        return buildTestCard(tests[index]);
      },
    );
  }

  void _showCreeperCreatorDialog() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => CreeperCreatorDialog(
        parentId: widget.parentId,
        familyId: widget.familyId,
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('👾 Nová Creeper výzva bola priradená deťom!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    }
  }

  Widget _buildCreeperTab(
    AuthProvider authProvider,
    LanguageProvider langProvider,
    bool isDark,
    Color parentColor,
  ) {
    final creeperProvider = context.watch<CreeperProvider>();
    final isSk = langProvider.languageCode == 'sk';
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade200;

    final defaultQuest = CreeperQuestModel.buildDefaultUnit3Quest(familyId: widget.familyId);
    final allQuests = [...creeperProvider.quests, defaultQuest];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isSk ? '👾 Creeper Angličtina' : '👾 Creeper English',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: textColor),
              ),
              InkWell(
                onTap: _showCreeperCreatorDialog,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_rounded, size: 16, color: Color(0xFF10B981)),
                      const SizedBox(width: 4),
                      Text(
                        isSk ? 'Nová výzva' : 'New Quest',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: creeperProvider.isLoading
              ? Center(child: CircularProgressIndicator(color: parentColor))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: allQuests.length,
                  itemBuilder: (context, index) {
                    final q = allQuests[index];
                    final isDone = q.status == 'completed';
                    String assigneeName = isSk ? 'Všetky deti' : 'All children';
                    if (q.childId != 'all') {
                      final match = authProvider.children.where((c) => c.uid == q.childId);
                      if (match.isNotEmpty) assigneeName = match.first.displayName;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDone
                              ? const Color(0xFF10B981).withOpacity(0.4)
                              : borderColor,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Text('👾', style: TextStyle(fontSize: 22)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      q.title,
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: textColor),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${q.words.length} ${isSk ? 'slovíčok' : 'words'} • $assigneeName${q.deadline.isNotEmpty ? ' • ⏰ ${q.deadline}' : ''}',
                                      style: TextStyle(fontSize: 12, color: subTextColor),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: isSk ? 'Resetovať body výzvy' : 'Reset quest points',
                                icon: const Icon(Icons.restart_alt_rounded, color: Colors.orange, size: 20),
                                onPressed: () async {
                                  await creeperProvider.resetQuestProgress(widget.familyId, q);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('🔄 Body pre „${q.title}“ boli resetované.'),
                                        backgroundColor: const Color(0xFF10B981),
                                      ),
                                    );
                                  }
                                },
                              ),
                              if (!q.isDefaultPractice)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                  onPressed: () => creeperProvider.deleteQuest(widget.familyId, q.id),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '🪙 +${q.rewardPoints} b.',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF10B981)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '💥 -${q.penaltyPoints} b.',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.redAccent),
                                ),
                              ),
                              const Spacer(),
                              ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => CreeperGameScreen(quest: q)),
                                  );
                                },
                                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                label: Text(isSk ? 'Vyskúšať' : 'Preview', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: parentColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
