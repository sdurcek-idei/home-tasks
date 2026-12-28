import '../../domain/entities/book_entity.dart';
import '../../domain/repositories/book_diary_repository.dart';
import '../datasources/book_diary_service.dart';
import '../models/book_model.dart';

class BookDiaryRepositoryImpl implements BookDiaryRepository {
  final BookDiaryService _service;

  BookDiaryRepositoryImpl(this._service);

  @override
  Future<void> saveBook(BookEntity book) async {
    await _service.saveBook(BookModel.fromEntity(book));
  }

  @override
  Future<void> deleteBook(String id) async {
    await _service.deleteBook(id);
  }

  @override
  Stream<List<BookEntity>> streamBooksForChild(String childId) {
    return _service.streamBooksForChild(childId).map((list) => list.map((e) => e as BookEntity).toList());
  }

  @override
  Stream<List<BookEntity>> streamBooksForFamily(String familyId) {
    return _service.streamBooksForFamily(familyId).map((list) => list.map((e) => e as BookEntity).toList());
  }
}
