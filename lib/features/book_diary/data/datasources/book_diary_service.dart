import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/errors/failures.dart';
import '../models/book_model.dart';

class BookDiaryService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Mock database in-memory
  static final List<BookModel> _mockBooks = [
    BookModel(
      id: 'book_mock_1',
      familyId: 'family_mock_id',
      childId: 'child_mock_lili',
      title: 'Malý princ 🌹',
      author: 'Antoine de Saint-Exupéry',
      notes: 'Príbeh o pilotovi, ktorý stroskotá v saharskej púšti a stretáva Malého princa. Rozprávajú sa o vesmíre, jeho malej planéte s jedinou milovanou ružou, o dospelých, ktorí stratili fantáziu, a o priateľstve s líškou, ktorá ho naučí, že dobre vidíme iba srdcom a to hlavné je očiam neviditeľné.',
      isRequired: true,
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    BookModel(
      id: 'book_mock_2',
      familyId: 'family_mock_id',
      childId: 'child_mock_lili',
      title: 'Harry Potter a Kameň mudrcov ⚡',
      author: 'J.K. Rowling',
      notes: 'Harry Potter je obyčajný chlapec, ktorý žije u svojej tety a strýka, kde ho vôbec nemajú radi. Na svoje 11. narodeniny však zistí, že je čarodejník a odchádza na Rokfortskú strednú školu čarodejnícku. Tam zažíva prvé dobrodružstvá so svojimi priateľmi Ronom a Hermionou, učí sa kúzla a nakoniec čelí zlému Lordovi Voldemortovi.',
      isRequired: false,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  static final StreamController<List<BookModel>> _booksStreamController = StreamController<List<BookModel>>.broadcast();

  BookDiaryService() {
    if (AppConfig.useMockData) {
      _booksStreamController.add(_mockBooks);
    }
  }

  Future<void> saveBook(BookModel book) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final idx = _mockBooks.indexWhere((b) => b.id == book.id);
      if (idx != -1) {
        _mockBooks[idx] = book;
      } else {
        _mockBooks.add(book);
      }
      _booksStreamController.add(List.from(_mockBooks));
      return;
    }

    try {
      await _firestore.collection('book_diary').doc(book.id).set(book.toMap());
    } catch (e) {
      throw DatabaseFailure("Failed to save book summary: $e");
    }
  }

  Future<void> deleteBook(String bookId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      _mockBooks.removeWhere((b) => b.id == bookId);
      _booksStreamController.add(List.from(_mockBooks));
      return;
    }

    try {
      await _firestore.collection('book_diary').doc(bookId).delete();
    } catch (e) {
      throw DatabaseFailure("Failed to delete book summary: $e");
    }
  }

  Stream<List<BookModel>> streamBooksForChild(String childId) async* {
    if (AppConfig.useMockData) {
      yield _mockBooks.where((b) => b.childId == childId).toList();
      yield* _booksStreamController.stream.map((list) =>
          list.where((b) => b.childId == childId).toList());
      return;
    }

    yield* _firestore
        .collection('book_diary')
        .where('childId', isEqualTo: childId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => BookModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<BookModel>> streamBooksForFamily(String familyId) async* {
    if (AppConfig.useMockData) {
      yield _mockBooks.where((b) => b.familyId == familyId).toList();
      yield* _booksStreamController.stream.map((list) =>
          list.where((b) => b.familyId == familyId).toList());
      return;
    }

    yield* _firestore
        .collection('book_diary')
        .where('familyId', isEqualTo: familyId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => BookModel.fromMap(doc.data(), doc.id))
            .toList());
  }
}
