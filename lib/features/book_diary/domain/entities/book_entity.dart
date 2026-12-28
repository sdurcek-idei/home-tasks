class ReadingLogEntry {
  final String id;
  final String date; // YYYY-MM-DD
  final int pagesRead;
  final int minutesRead;
  final int? toPage;
  final String summary;
  final bool wasRequestedByParent;
  final DateTime createdAt;

  const ReadingLogEntry({
    required this.id,
    required this.date,
    required this.pagesRead,
    this.minutesRead = 0,
    this.toPage,
    this.summary = '',
    this.wasRequestedByParent = false,
    required this.createdAt,
  });

  factory ReadingLogEntry.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return ReadingLogEntry(
      id: (map['id'] ?? '') as String,
      date: (map['date'] ?? '') as String,
      pagesRead: (map['pagesRead'] as num? ?? 0).toInt(),
      minutesRead: (map['minutesRead'] as num? ?? 0).toInt(),
      toPage: (map['toPage'] as num?)?.toInt(),
      summary: (map['summary'] ?? '') as String,
      wasRequestedByParent: (map['wasRequestedByParent'] ?? false) as bool,
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'pagesRead': pagesRead,
      'minutesRead': minutesRead,
      if (toPage != null) 'toPage': toPage,
      'summary': summary,
      'wasRequestedByParent': wasRequestedByParent,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class BookEntity {
  final String id;
  final String familyId;
  final String childId;
  final String title;
  final String author;
  final String notes;
  final bool isRequired;
  final DateTime createdAt;
  final int totalPages;
  final int currentPage;
  final bool isFinished;
  final bool summaryRequested;
  final String? summaryRequestPrompt;
  final List<ReadingLogEntry> readingLogs;
  final bool isApproved;

  const BookEntity({
    required this.id,
    required this.familyId,
    required this.childId,
    required this.title,
    required this.author,
    required this.notes,
    this.isRequired = false,
    required this.createdAt,
    this.totalPages = 0,
    this.currentPage = 0,
    this.isFinished = false,
    this.summaryRequested = false,
    this.summaryRequestPrompt,
    this.readingLogs = const [],
    this.isApproved = true,
  });

  static String todayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int get todayPagesRead {
    final today = todayDateString();
    return readingLogs
        .where((l) => l.date == today)
        .fold<int>(0, (sum, l) => sum + l.pagesRead);
  }

  int get totalPagesLogged {
    return readingLogs.fold<int>(0, (sum, l) => sum + l.pagesRead);
  }

  ReadingLogEntry? get latestLog {
    if (readingLogs.isEmpty) return null;
    final sorted = List<ReadingLogEntry>.from(readingLogs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted.first;
  }

  BookEntity copyWith({
    String? id,
    String? familyId,
    String? childId,
    String? title,
    String? author,
    String? notes,
    bool? isRequired,
    DateTime? createdAt,
    int? totalPages,
    int? currentPage,
    bool? isFinished,
    bool? summaryRequested,
    String? summaryRequestPrompt,
    bool clearSummaryRequestPrompt = false,
    List<ReadingLogEntry>? readingLogs,
    bool? isApproved,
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
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      isFinished: isFinished ?? this.isFinished,
      summaryRequested: summaryRequested ?? this.summaryRequested,
      summaryRequestPrompt: clearSummaryRequestPrompt
          ? null
          : (summaryRequestPrompt ?? this.summaryRequestPrompt),
      readingLogs: readingLogs ?? this.readingLogs,
      isApproved: isApproved ?? this.isApproved,
    );
  }
}
