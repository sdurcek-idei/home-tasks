class BookEntity {
  final String id;
  final String familyId;
  final String childId;
  final String title;
  final String author;
  final String notes;
  final bool isRequired;
  final DateTime createdAt;

  const BookEntity({
    required this.id,
    required this.familyId,
    required this.childId,
    required this.title,
    required this.author,
    required this.notes,
    this.isRequired = false,
    required this.createdAt,
  });

  BookEntity copyWith({
    String? id,
    String? familyId,
    String? childId,
    String? title,
    String? author,
    String? notes,
    bool? isRequired,
    DateTime? createdAt,
  }) {
    return BookEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      childId: childId ?? this.childId,
      title: title ?? this.title,
      author: author ?? this.author,
      notes: notes ?? this.notes,
      isRequired: isRequired ?? this.isRequired,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
