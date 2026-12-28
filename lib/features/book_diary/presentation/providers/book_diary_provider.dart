import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/book_entity.dart';
import '../../domain/repositories/book_diary_repository.dart';

class BookDiaryProvider extends ChangeNotifier {
  final BookDiaryRepository _repository;

  List<BookEntity> _books = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<BookEntity>>? _booksSubscription;

  List<BookEntity> get books => _books;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  BookDiaryProvider(this._repository);

  void subscribeToBooksForChild(String childId) {
    _cancelSubscription();
    _isLoading = true;
    notifyListeners();

    _booksSubscription = _repository.streamBooksForChild(childId).listen(
      (list) {
        _books = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (err) {
        _errorMessage = err.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void subscribeToBooksForFamily(String familyId) {
    _cancelSubscription();
    _isLoading = true;
    notifyListeners();

    _booksSubscription = _repository.streamBooksForFamily(familyId).listen(
      (list) {
        _books = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (err) {
        _errorMessage = err.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> saveBook({
    String? id,
    required String familyId,
    required String childId,
    required String title,
    required String author,
    required String notes,
    required bool isRequired,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final book = BookEntity(
        id: id ?? const Uuid().v4(),
        familyId: familyId,
        childId: childId,
        title: title,
        author: author,
        notes: notes,
        isRequired: isRequired,
        createdAt: DateTime.now(),
      );

      await _repository.saveBook(book);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteBook(String bookId) async {
    _errorMessage = null;
    try {
      await _repository.deleteBook(bookId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void _cancelSubscription() {
    _booksSubscription?.cancel();
    _booksSubscription = null;
    _books = [];
  }

  @override
  void dispose() {
    _cancelSubscription();
    super.dispose();
  }
}
