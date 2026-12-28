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
    int? totalPages,
    bool? isApproved,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      BookEntity? existing;
      if (id != null) {
        for (final b in _books) {
          if (b.id == id) {
            existing = b;
            break;
          }
        }
      }

      final book = BookEntity(
        id: id ?? const Uuid().v4(),
        familyId: familyId,
        childId: childId,
        title: title,
        author: author,
        notes: notes,
        isRequired: isRequired,
        createdAt: existing?.createdAt ?? DateTime.now(),
        totalPages: totalPages ?? existing?.totalPages ?? 0,
        currentPage: existing?.currentPage ?? 0,
        isFinished: existing?.isFinished ?? false,
        summaryRequested: existing?.summaryRequested ?? false,
        summaryRequestPrompt: existing?.summaryRequestPrompt,
        readingLogs: existing?.readingLogs ?? const [],
        isApproved: isApproved ?? existing?.isApproved ?? true,
      );

      await _repository.saveBook(book);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> approveBook(BookEntity book) async {
    _errorMessage = null;
    try {
      await _repository.saveBook(book.copyWith(isApproved: true));
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> addReadingLog({
    required BookEntity book,
    required int pagesRead,
    int minutesRead = 0,
    int? toPage,
    required String summary,
  }) async {
    _errorMessage = null;
    try {
      final entry = ReadingLogEntry(
        id: const Uuid().v4(),
        date: BookEntity.todayDateString(),
        pagesRead: pagesRead,
        minutesRead: minutesRead,
        toPage: toPage,
        summary: summary.trim(),
        wasRequestedByParent: book.summaryRequested && summary.trim().isNotEmpty,
        createdAt: DateTime.now(),
      );

      final updatedLogs = [...book.readingLogs, entry];
      final nextPage = toPage ?? (book.currentPage + pagesRead);
      final reachedEnd = book.totalPages > 0 && nextPage >= book.totalPages;
      final answeredRequest = book.summaryRequested && summary.trim().isNotEmpty;

      final updatedBook = book.copyWith(
        readingLogs: updatedLogs,
        currentPage: nextPage,
        isFinished: book.isFinished || reachedEnd,
        summaryRequested: answeredRequest ? false : book.summaryRequested,
        clearSummaryRequestPrompt: answeredRequest,
      );

      await _repository.saveBook(updatedBook);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> requestSummary({
    required BookEntity book,
    String? prompt,
  }) async {
    _errorMessage = null;
    try {
      final updatedBook = book.copyWith(
        summaryRequested: true,
        summaryRequestPrompt: (prompt != null && prompt.trim().isNotEmpty)
            ? prompt.trim()
            : 'Napíš mi prosím, o čom si dnes čítal/a.',
      );
      await _repository.saveBook(updatedBook);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> clearSummaryRequest(BookEntity book) async {
    _errorMessage = null;
    try {
      final updatedBook = book.copyWith(
        summaryRequested: false,
        clearSummaryRequestPrompt: true,
      );
      await _repository.saveBook(updatedBook);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleBookFinished(BookEntity book) async {
    _errorMessage = null;
    try {
      final updatedBook = book.copyWith(isFinished: !book.isFinished);
      await _repository.saveBook(updatedBook);
    } catch (e) {
      _errorMessage = e.toString();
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
