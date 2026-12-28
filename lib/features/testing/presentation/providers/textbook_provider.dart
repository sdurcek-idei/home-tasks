import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/services/app_config.dart';
import '../../data/models/textbook_model.dart';
import '../../data/services/gemini_service.dart';

class TextbookProvider extends ChangeNotifier {
  List<TextbookModel> _textbooks = [];
  List<TextbookPageModel> _activePages = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<TextbookModel> get textbooks => _textbooks;
  List<TextbookPageModel> get activePages => _activePages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Mock database lists
  static final List<TextbookModel> _mockTextbooks = [
    TextbookModel(
      id: 'mock_tb1',
      title: 'Matematika 2. ročník',
      subject: 'Matematika',
      grade: 2,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    TextbookModel(
      id: 'mock_tb2',
      title: 'Slovenský jazyk 2. ročník',
      subject: 'Slovenský jazyk',
      grade: 2,
      createdAt: DateTime.now().subtract(const Duration(days: 28)),
    ),
  ];

  static final Map<String, List<TextbookPageModel>> _mockPages = {
    'mock_tb1': [
      const TextbookPageModel(
        pageNumber: 5,
        chapter: 'Sčítanie do 20 s prechodom',
        concepts: 'Sčítanie s prechodom cez desiatku. Príklady typu: 9+5=14, 8+7=15. Slovné úlohy.',
        imageUrl: '',
      ),
      const TextbookPageModel(
        pageNumber: 15,
        chapter: 'Sčítanie desiatok do 100',
        concepts: 'Sčítanie celých desiatok. Príklady typu: 40+30=70, 20+60=80.',
        imageUrl: '',
      ),
    ],
    'mock_tb2': [
      const TextbookPageModel(
        pageNumber: 8,
        chapter: 'Vybrané slová po B',
        concepts: 'Vybrané slová po B (bystrý, bylina, býk, bývať...). Precvičovanie pravopisu i/y.',
        imageUrl: '',
      ),
    ]
  };

  /// Loads textbooks from Firestore (or mock data)
  Future<void> loadTextbooks(String familyId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        _textbooks = List.from(_mockTextbooks);
      } else {
        final snap = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('textbooks')
            .orderBy('createdAt', descending: true)
            .get();
        _textbooks = snap.docs.map((doc) => TextbookModel.fromMap(doc.data(), doc.id)).toList();
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adds a new textbook
  Future<void> addTextbook({
    required String familyId,
    required String title,
    required String subject,
    required int grade,
    String? fileUrl,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final id = const Uuid().v4();
      final newBook = TextbookModel(
        id: id,
        title: title,
        subject: subject,
        grade: grade,
        createdAt: DateTime.now(),
        fileUrl: fileUrl,
      );

      if (AppConfig.useMockData) {
        _mockTextbooks.insert(0, newBook);
        _textbooks = List.from(_mockTextbooks);
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('textbooks')
            .doc(id)
            .set(newBook.toMap());
        _textbooks.insert(0, newBook);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads pages of a specific textbook
  Future<void> loadPages(String familyId, String textbookId) async {
    _isLoading = true;
    _errorMessage = null;
    _activePages = [];
    notifyListeners();

    try {
      if (AppConfig.useMockData) {
        _activePages = List.from(_mockPages[textbookId] ?? []);
        _activePages.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
      } else {
        final snap = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('textbooks')
            .doc(textbookId)
            .collection('pages')
            .orderBy('pageNumber')
            .get();
        _activePages = snap.docs.map((doc) => TextbookPageModel.fromMap(doc.data())).toList();
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adds a new scanned page (triggers Gemini concept extraction)
  Future<void> addPage({
    required String familyId,
    required String textbookId,
    required String subject,
    required int pageNumber,
    required String chapter,
    required Uint8List imageBytes,
    required String mimeType,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Run Gemini extraction
      final concepts = await GeminiService.extractConceptsFromImage(
        imageBytes: imageBytes,
        mimeType: mimeType,
        subject: subject,
        pageNumber: pageNumber,
      );

      // In real mode, image would be uploaded to storage (skipping here for simplicity, or we could upload,
      // but keeping imageUrl empty is fine for test generation prompt which only uses concepts!)
      String imageUrl = '';

      final newPage = TextbookPageModel(
        pageNumber: pageNumber,
        chapter: chapter.isEmpty ? 'Kapitola na strane $pageNumber' : chapter,
        concepts: concepts,
        imageUrl: imageUrl,
      );

      if (AppConfig.useMockData) {
        if (!_mockPages.containsKey(textbookId)) {
          _mockPages[textbookId] = [];
        }
        // Remove page if already exists in mock
        _mockPages[textbookId]!.removeWhere((e) => e.pageNumber == pageNumber);
        _mockPages[textbookId]!.add(newPage);
        _activePages = List.from(_mockPages[textbookId] ?? []);
        _activePages.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
      } else {
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyId)
            .collection('textbooks')
            .doc(textbookId)
            .collection('pages')
            .doc(pageNumber.toString())
            .set(newPage.toMap());
            
        // Reload pages
        _activePages.removeWhere((e) => e.pageNumber == pageNumber);
        _activePages.add(newPage);
        _activePages.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
