import '../../domain/entities/book_entity.dart';

abstract class BookDiaryRepository {
  Future<void> saveBook(BookEntity book);
  Future<void> deleteBook(String id);
  Stream<List<BookEntity>> streamBooksForChild(String childId);
  Stream<List<BookEntity>> streamBooksForFamily(String familyId);
}
