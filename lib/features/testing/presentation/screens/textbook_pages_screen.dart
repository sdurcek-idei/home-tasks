import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/textbook_provider.dart';
import '../../data/models/textbook_model.dart';

class TextbookPagesScreen extends StatefulWidget {
  final TextbookModel textbook;
  final String familyId;

  const TextbookPagesScreen({
    super.key,
    required this.textbook,
    required this.familyId,
  });

  @override
  State<TextbookPagesScreen> createState() => _TextbookPagesScreenState();
}

class _TextbookPagesScreenState extends State<TextbookPagesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TextbookProvider>(context, listen: false)
          .loadPages(widget.familyId, widget.textbook.id);
    });
  }

  void _showAddPageDialog() {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final textbookProvider = Provider.of<TextbookProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final parentColor = AppColors.getThemeColorByIndex(authProvider.currentUser?.themeIndex ?? 0);
    final t = langProvider.translate;

    final pageController = TextEditingController();
    final chapterController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    File? imageFile;
    bool isScanning = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> pickImage(ImageSource source) async {
              final picker = ImagePicker();
              final picked = await picker.pickImage(
                source: source,
                maxWidth: 1024,
                maxHeight: 1024,
                imageQuality: 85,
              );

              if (picked != null) {
                setState(() {
                  imageFile = File(picked.path);
                });
              }
            }

            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text(
                langProvider.languageCode == 'sk' ? 'Odfotiť novú stranu' : 'Scan New Page',
                style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textDark),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: pageController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                        decoration: InputDecoration(
                          labelText: langProvider.languageCode == 'sk' ? 'Číslo strany' : 'Page Number',
                          labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade700),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return langProvider.languageCode == 'sk' ? 'Zadajte číslo strany' : 'Enter page number';
                          }
                          final num = int.tryParse(val);
                          if (num == null || num <= 0) {
                            return langProvider.languageCode == 'sk' ? 'Zadajte kladné číslo' : 'Enter a positive number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: chapterController,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textDark),
                        decoration: InputDecoration(
                          labelText: langProvider.languageCode == 'sk' ? 'Názov kapitoly' : 'Chapter Name',
                          labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade700),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return langProvider.languageCode == 'sk' ? 'Zadajte názov kapitoly' : 'Enter chapter name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      if (imageFile == null) ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickImage(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_rounded),
                                label: Text(t('take_photo_btn')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickImage(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_rounded),
                                label: Text(langProvider.languageCode == 'sk' ? 'Z galérie' : 'Gallery'),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Container(
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(image: FileImage(imageFile!), fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => setState(() => imageFile = null),
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          label: Text(
                            langProvider.languageCode == 'sk' ? 'Vymazať fotku' : 'Remove photo',
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      ],
                      if (isScanning) ...[
                        const SizedBox(height: 16),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(strokeWidth: 2.5),
                            SizedBox(width: 12),
                            Text("Gemini číta stránku... 🧠", style: TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isScanning ? null : () => Navigator.of(dialogContext).pop(),
                  child: Text(t('cancel_btn'), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  onPressed: (isScanning || imageFile == null)
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            setState(() {
                              isScanning = true;
                            });

                            try {
                              final bytes = await imageFile!.readAsBytes();
                              final pageNum = int.parse(pageController.text);
                              final chapter = chapterController.text;

                              await textbookProvider.addPage(
                                familyId: widget.familyId,
                                textbookId: widget.textbook.id,
                                subject: widget.textbook.subject,
                                pageNumber: pageNum,
                                chapter: chapter,
                                imageBytes: bytes,
                                mimeType: 'image/jpeg',
                              );

                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Stránka úspešne naskenovaná a pridaná! 📖"),
                                    backgroundColor: AppColors.approved,
                                  ),
                                );
                              }
                            } catch (e) {
                              setState(() {
                                isScanning = false;
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Chyba: $e'), backgroundColor: Colors.redAccent),
                                );
                              }
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: parentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    langProvider.languageCode == 'sk' ? 'Skenovať' : 'Scan',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textbookProvider = Provider.of<TextbookProvider>(context);
    final langProvider = Provider.of<LanguageProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final parentThemeIndex = authProvider.currentUser?.themeIndex ?? 0;
    final parentColor = AppColors.getThemeColorByIndex(parentThemeIndex);
    final parentGradient = AppColors.getThemeGradientByIndex(parentThemeIndex);
    final t = langProvider.translate;

    final pages = textbookProvider.activePages;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      appBar: AppBar(
        title: Text(widget.textbook.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: parentGradient,
          ),
        ),
      ),
      body: textbookProvider.isLoading
          ? Center(child: CircularProgressIndicator(color: parentColor))
          : (pages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.menu_book_rounded, size: 60, color: isDark ? Colors.white38 : AppColors.textLight.withOpacity(0.5)),
                      const SizedBox(height: 12),
                      Text(
                        langProvider.languageCode == 'sk'
                            ? 'Žiadne naskenované stránky.\nOdfotťe prvú stránku!'
                            : 'No scanned pages yet.\nScan the first page!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: isDark ? Colors.white60 : AppColors.textLight.withOpacity(0.8), fontSize: 16),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: pages.length,
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                      surfaceTintColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: isDark ? Colors.white.withOpacity(0.14) : Colors.transparent),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: parentColor.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    "Strana ${page.pageNumber}",
                                    style: TextStyle(
                                      color: parentColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Text(
                                  page.chapter,
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
                                ),
                              ],
                            ),
                            Divider(height: 20, color: isDark ? Colors.white12 : Colors.grey.shade200),
                            Text(
                              "Prebraná látka (Analyzované modelom Gemini):",
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white60 : AppColors.textLight),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              page.concepts,
                              style: TextStyle(fontSize: 13, color: isDark ? Colors.white : AppColors.textDark, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8),
        child: FloatingActionButton.extended(
          onPressed: _showAddPageDialog,
          backgroundColor: parentColor,
          icon: const Icon(Icons.camera_alt, color: Colors.white),
          label: Text(
            langProvider.languageCode == 'sk' ? 'Odfotiť stranu' : 'Scan Page',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
