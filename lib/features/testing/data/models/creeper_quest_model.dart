import 'package:cloud_firestore/cloud_firestore.dart';

class CreeperWordModel {
  final String word;
  final String translation;
  final String phonetic;
  final String hint;
  final String? svg;

  const CreeperWordModel({
    required this.word,
    required this.translation,
    this.phonetic = '',
    this.hint = '',
    this.svg,
  });

  factory CreeperWordModel.fromMap(Map<String, dynamic> map) {
    return CreeperWordModel(
      word: (map['word'] as String? ?? '').trim().toUpperCase(),
      translation: (map['translation'] as String? ?? '').trim(),
      phonetic: (map['phonetic'] as String? ?? '').trim(),
      hint: (map['hint'] as String? ?? '').trim(),
      svg: map['svg'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'word': word.toUpperCase(),
      'translation': translation,
      'phonetic': phonetic,
      'hint': hint,
      if (svg != null && svg!.isNotEmpty) 'svg': svg,
    };
  }
}

class CreeperQuestModel {
  final String id;
  final String title;
  final String childId; // specific child UID or 'all'
  final String parentId;
  final String familyId;
  final String deadline;
  final int rewardPoints;
  final int penaltyPoints;
  final int maxMistakes;
  final String status; // 'pending' | 'completed'
  final int attempts;
  final int? bestMistakes;
  final DateTime createdAt;
  final DateTime? completedAt;
  final List<CreeperWordModel> words;
  final bool isDefaultPractice;

  const CreeperQuestModel({
    required this.id,
    required this.title,
    required this.childId,
    required this.parentId,
    required this.familyId,
    this.deadline = '',
    this.rewardPoints = 50,
    this.penaltyPoints = 20,
    this.maxMistakes = 10,
    this.status = 'pending',
    this.attempts = 0,
    this.bestMistakes,
    required this.createdAt,
    this.completedAt,
    required this.words,
    this.isDefaultPractice = false,
  });

  factory CreeperQuestModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    final rawWords = map['words'] as List<dynamic>? ?? [];
    final wordsList = rawWords
        .map((e) => CreeperWordModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .where((w) => w.word.isNotEmpty)
        .toList();

    return CreeperQuestModel(
      id: id,
      title: map['title'] as String? ?? 'Creeper Angličtina',
      childId: map['childId'] as String? ?? 'all',
      parentId: map['parentId'] as String? ?? '',
      familyId: map['familyId'] as String? ?? '',
      deadline: map['deadline'] as String? ?? '',
      rewardPoints: (map['rewardPoints'] as num? ?? 50).toInt(),
      penaltyPoints: (map['penaltyPoints'] as num? ?? 20).toInt(),
      maxMistakes: (map['maxMistakes'] as num? ?? 10).toInt(),
      status: map['status'] as String? ?? 'pending',
      attempts: (map['attempts'] as num? ?? 0).toInt(),
      bestMistakes: (map['bestMistakes'] as num?)?.toInt(),
      createdAt: parseDate(map['createdAt']),
      completedAt: map['completedAt'] != null ? parseDate(map['completedAt']) : null,
      words: wordsList,
      isDefaultPractice: map['isDefaultPractice'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'childId': childId,
      'parentId': parentId,
      'familyId': familyId,
      'deadline': deadline,
      'rewardPoints': rewardPoints,
      'penaltyPoints': penaltyPoints,
      'maxMistakes': maxMistakes,
      'status': status,
      'attempts': attempts,
      'bestMistakes': bestMistakes,
      'createdAt': Timestamp.fromDate(createdAt),
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'words': words.map((w) => w.toMap()).toList(),
      'isDefaultPractice': isDefaultPractice,
    };
  }

  CreeperQuestModel copyWith({
    String? id,
    String? title,
    String? childId,
    String? parentId,
    String? familyId,
    String? deadline,
    int? rewardPoints,
    int? penaltyPoints,
    int? maxMistakes,
    String? status,
    int? attempts,
    int? bestMistakes,
    DateTime? createdAt,
    DateTime? completedAt,
    List<CreeperWordModel>? words,
    bool? isDefaultPractice,
  }) {
    return CreeperQuestModel(
      id: id ?? this.id,
      title: title ?? this.title,
      childId: childId ?? this.childId,
      parentId: parentId ?? this.parentId,
      familyId: familyId ?? this.familyId,
      deadline: deadline ?? this.deadline,
      rewardPoints: rewardPoints ?? this.rewardPoints,
      penaltyPoints: penaltyPoints ?? this.penaltyPoints,
      maxMistakes: maxMistakes ?? this.maxMistakes,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      bestMistakes: bestMistakes ?? this.bestMistakes,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      words: words ?? this.words,
      isDefaultPractice: isDefaultPractice ?? this.isDefaultPractice,
    );
  }

  /// Built-in Unit 3 starter quest ported from anglictina-hra/words.js
  static CreeperQuestModel buildDefaultUnit3Quest({
    required String familyId,
    String childId = 'all',
  }) {
    return CreeperQuestModel(
      id: 'default_unit_3_body',
      title: 'Unit 3: This is my nose! (Časti tela)',
      childId: childId,
      parentId: 'system',
      familyId: familyId,
      deadline: 'Tréning kedykoľvek',
      rewardPoints: 50,
      penaltyPoints: 20,
      maxMistakes: 10,
      status: 'pending',
      createdAt: DateTime(2026, 1, 1),
      isDefaultPractice: true,
      words: defaultUnit3Words,
    );
  }

  static String getEmojiForWord(String word) {
    final map = <String, String>{
      'ARMS': '💪',
      'NOSE': '👃',
      'FACE': '😊',
      'LEGS': '🦵',
      'EARS': '👂',
      'FINGERS': '🖐️',
      'HANDS': '👏',
      'EYES': '👀',
      'EYEBROWS': '🤨',
      'SHOULDERS': '🎒',
      'DOG': '🐶',
      'CAT': '🐱',
      'BIRD': '🐦',
      'FISH': '🐟',
      'CAR': '🚗',
      'BOOK': '📖',
      'APPLE': '🍎',
      'WATER': '💧',
      'SUN': '☀️',
      'TREE': '🌳',
      'HOUSE': '🏠',
      'BALL': '⚽',
      'SCHOOL': '🏫',
      'FAMILY': '👨‍👩‍👧‍👦',
      'FRIEND': '🤝',
      'STAR': '⭐',
    };
    return map[word.toUpperCase()] ?? '🇬🇧';
  }

  static const List<CreeperWordModel> defaultUnit3Words = [
    CreeperWordModel(
      word: 'ARMS',
      translation: 'Paže / Ruky',
      phonetic: '/ɑːmz/',
      hint: 'Obe naše paže, ktorými objímame a cvičíme.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <ellipse cx="80" cy="115" rx="24" ry="35" fill="#93C5FD" stroke="#1E40AF" stroke-width="3"/>
        <circle cx="80" cy="55" r="20" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
        <path d="M 60 95 L 20 80 L 15 95 L 55 110 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="3" stroke-linejoin="round"/>
        <path d="M 100 95 L 140 80 L 145 95 L 105 110 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="3" stroke-linejoin="round"/>
        <circle cx="16" cy="88" r="8" fill="#FFE0BD" stroke="#C68642" stroke-width="2"/>
        <circle cx="144" cy="88" r="8" fill="#FFE0BD" stroke="#C68642" stroke-width="2"/>
        <path d="M 35 68 L 35 78" stroke="#EF4444" stroke-width="4" stroke-linecap="round"/>
        <path d="M 125 68 L 125 78" stroke="#EF4444" stroke-width="4" stroke-linecap="round"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'NOSE',
      translation: 'Nos',
      phonetic: '/nəʊz/',
      hint: 'Čím voniame kvietky a koláčiky?',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <ellipse cx="80" cy="80" rx="55" ry="60" fill="#FFF1E6" stroke="#E0A96D" stroke-width="3"/>
        <path d="M 80 45 Q 76 80 68 100 Q 64 114 80 116 Q 96 114 92 100" fill="#FFE0BD" stroke="#C68642" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
        <ellipse cx="70" cy="108" rx="6" ry="4" fill="#8D5524"/>
        <ellipse cx="90" cy="108" rx="6" ry="4" fill="#8D5524"/>
        <circle cx="45" cy="100" r="8" fill="#FFB6C1" opacity="0.6"/>
        <circle cx="115" cy="100" r="8" fill="#FFB6C1" opacity="0.6"/>
        <path d="M 70 128 Q 80 135 90 128" fill="none" stroke="#C68642" stroke-width="3" stroke-linecap="round"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'FACE',
      translation: 'Tvár',
      phonetic: '/feɪs/',
      hint: 'Celá naša usmievavá tvárička s očami a líčkami.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <circle cx="80" cy="80" r="54" fill="#FFE0BD" stroke="#C68642" stroke-width="4"/>
        <path d="M 32 68 C 30 30, 130 30, 128 68 C 115 50, 45 50, 32 68 Z" fill="#6A4E23"/>
        <ellipse cx="60" cy="78" rx="6" ry="7" fill="#1E293B"/>
        <circle cx="62" cy="76" r="2" fill="#FFFFFF"/>
        <ellipse cx="100" cy="78" rx="6" ry="7" fill="#1E293B"/>
        <circle cx="102" cy="76" r="2" fill="#FFFFFF"/>
        <path d="M 52 68 Q 60 63 68 68" fill="none" stroke="#6A4E23" stroke-width="3.5" stroke-linecap="round"/>
        <path d="M 92 68 Q 100 63 108 68" fill="none" stroke="#6A4E23" stroke-width="3.5" stroke-linecap="round"/>
        <ellipse cx="80" cy="88" rx="4" ry="2.5" fill="#C68642"/>
        <path d="M 60 102 Q 80 125 100 102 Z" fill="#EF4444" stroke="#B91C1C" stroke-width="2"/>
        <path d="M 66 103 Q 80 106 94 103" fill="none" stroke="#FFFFFF" stroke-width="4"/>
        <circle cx="48" cy="95" r="8" fill="#F472B6" opacity="0.6"/>
        <circle cx="112" cy="95" r="8" fill="#F472B6" opacity="0.6"/>
        <circle cx="26" cy="82" r="8" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
        <circle cx="134" cy="82" r="8" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'LEGS',
      translation: 'Nohy',
      phonetic: '/leɡz/',
      hint: 'Obe nohy, ktoré nám pomáhajú behať a skákať.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <rect x="45" y="25" width="70" height="30" rx="4" fill="#3B82F6" stroke="#1D4ED8" stroke-width="3"/>
        <path d="M 52 55 L 50 115 L 68 115 L 70 55 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
        <path d="M 90 55 L 92 115 L 110 115 L 108 55 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
        <rect x="49" y="112" width="20" height="10" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2"/>
        <rect x="91" y="112" width="20" height="10" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2"/>
        <path d="M 45 122 L 72 122 C 75 122, 75 136, 65 136 L 40 136 C 36 136, 38 122, 45 122 Z" fill="#EF4444" stroke="#991B1B" stroke-width="2"/>
        <path d="M 87 122 L 114 122 C 117 122, 117 136, 107 136 L 82 136 C 78 136, 80 122, 87 122 Z" fill="#EF4444" stroke="#991B1B" stroke-width="2"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'EARS',
      translation: 'Uši',
      phonetic: '/ɪəz/',
      hint: 'Obe ušká, ktorými počúvame pesničky a rozprávky.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <ellipse cx="80" cy="80" rx="42" ry="50" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
        <ellipse cx="65" cy="75" rx="4" ry="5" fill="#1E293B"/>
        <ellipse cx="95" cy="75" rx="4" ry="5" fill="#1E293B"/>
        <path d="M 72 98 Q 80 106 88 98" fill="none" stroke="#C68642" stroke-width="3" stroke-linecap="round"/>
        <path d="M 38 55 C 15 55, 12 95, 34 105 C 38 95, 36 68, 38 55 Z" fill="#FDE68A" stroke="#D97706" stroke-width="4" stroke-linejoin="round"/>
        <path d="M 30 70 C 22 75, 24 88, 32 92" fill="none" stroke="#D97706" stroke-width="3" stroke-linecap="round"/>
        <path d="M 122 55 C 145 55, 148 95, 126 105 C 122 95, 124 68, 122 55 Z" fill="#FDE68A" stroke="#D97706" stroke-width="4" stroke-linejoin="round"/>
        <path d="M 130 70 C 138 75, 136 88, 128 92" fill="none" stroke="#D97706" stroke-width="3" stroke-linecap="round"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'FINGERS',
      translation: 'Prsty (na rukách)',
      phonetic: '/ˈfɪŋɡəz/',
      hint: 'Desať prstíkov na rukách, ktorými ukazujeme a hráme sa.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <path d="M 65 145 L 65 110 L 42 100 C 34 94, 36 80, 48 82 L 67 94 L 62 45 C 62 34, 75 34, 75 45 L 75 85 L 80 35 C 80 24, 93 24, 93 35 L 93 85 L 97 40 C 97 29, 110 29, 110 40 L 110 88 L 114 56 C 114 46, 126 46, 126 56 L 123 110 C 123 140, 102 145, 82 145 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="4" stroke-linejoin="round"/>
        <circle cx="40" cy="80" r="4" fill="#EF4444"/>
        <circle cx="68" cy="35" r="4" fill="#3B82F6"/>
        <circle cx="86" cy="25" r="4" fill="#10B981"/>
        <circle cx="104" cy="30" r="4" fill="#F59E0B"/>
        <circle cx="120" cy="46" r="4" fill="#8B5CF6"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'HANDS',
      translation: 'Ruky (dlane)',
      phonetic: '/hændz/',
      hint: 'Obe naše dlane, ktorými tlieskame a mávame.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <g transform="translate(-10, 10)">
          <path d="M 45 130 L 45 105 L 30 98 C 24 93, 26 83, 34 85 L 48 93 L 45 58 C 45 50, 54 50, 54 58 L 54 86 L 58 50 C 58 42, 67 42, 67 50 L 67 86 L 71 55 C 71 47, 80 47, 80 55 L 80 88 L 83 67 C 83 60, 91 60, 91 67 L 88 105 C 88 126, 72 130, 58 130 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="3" stroke-linejoin="round"/>
        </g>
        <g transform="translate(65, 10)">
          <path d="M 45 130 L 45 105 L 30 98 C 24 93, 26 83, 34 85 L 48 93 L 45 58 C 45 50, 54 50, 54 58 L 54 86 L 58 50 C 58 42, 67 42, 67 50 L 67 86 L 71 55 C 71 47, 80 47, 80 55 L 80 88 L 83 67 C 83 60, 91 60, 91 67 L 88 105 C 88 126, 72 130, 58 130 Z" fill="#FFE0BD" stroke="#C68642" stroke-width="3" stroke-linejoin="round"/>
        </g>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'EYES',
      translation: 'Oči',
      phonetic: '/aɪz/',
      hint: 'Obe očká, ktorými sa pozeráme na svet.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <path d="M 15 80 Q 48 45 80 80 Q 48 115 15 80 Z" fill="#FFFFFF" stroke="#1E293B" stroke-width="4" stroke-linejoin="round"/>
        <circle cx="48" cy="80" r="17" fill="#3B82F6" stroke="#1D4ED8" stroke-width="2"/>
        <circle cx="48" cy="80" r="9" fill="#0F172A"/>
        <circle cx="44" cy="75" r="3.5" fill="#FFFFFF"/>
        <path d="M 80 80 Q 112 45 145 80 Q 112 115 80 80 Z" fill="#FFFFFF" stroke="#1E293B" stroke-width="4" stroke-linejoin="round"/>
        <circle cx="112" cy="80" r="17" fill="#3B82F6" stroke="#1D4ED8" stroke-width="2"/>
        <circle cx="112" cy="80" r="9" fill="#0F172A"/>
        <circle cx="108" cy="75" r="3.5" fill="#FFFFFF"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'EYEBROWS',
      translation: 'Obočie',
      phonetic: '/ˈaɪbraʊz/',
      hint: 'Dva oblúčiky nad očami, ktoré dvíhame pri prekvapení.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <path d="M 20 40 Q 80 20 140 40 L 140 120 Q 80 140 20 120 Z" fill="#FFF1E6"/>
        <ellipse cx="50" cy="95" rx="14" ry="10" fill="#FFFFFF" stroke="#333333" stroke-width="2.5"/>
        <circle cx="50" cy="95" r="6" fill="#3B82F6"/>
        <ellipse cx="110" cy="95" rx="14" ry="10" fill="#FFFFFF" stroke="#333333" stroke-width="2.5"/>
        <circle cx="110" cy="95" r="6" fill="#3B82F6"/>
        <path d="M 28 72 Q 50 50 74 68 Q 50 56 28 72 Z" fill="#854D0E" stroke="#713F12" stroke-width="2"/>
        <path d="M 86 68 Q 110 50 132 72 Q 110 56 86 68 Z" fill="#854D0E" stroke="#713F12" stroke-width="2"/>
      </svg>''',
    ),
    CreeperWordModel(
      word: 'SHOULDERS',
      translation: 'Ramená (plecia)',
      phonetic: '/ˈʃəʊldəz/',
      hint: 'Naše plecia a ramená, na ktorých nosíme batoh a hýbeme nimi.',
      svg: '''<svg viewBox="0 0 160 160" width="160" height="160" xmlns="http://www.w3.org/2000/svg">
        <circle cx="80" cy="45" r="22" fill="#FFE0BD" stroke="#C68642" stroke-width="3"/>
        <rect x="73" y="62" width="14" height="18" fill="#FFE0BD"/>
        <path d="M 70 76 L 30 88 C 20 92, 18 106, 26 112 L 32 145 L 128 145 L 134 112 C 142 106, 140 92, 130 88 L 90 76 Z" fill="#3B82F6" stroke="#1D4ED8" stroke-width="3.5" stroke-linejoin="round"/>
        <ellipse cx="34" cy="98" rx="14" ry="12" fill="#FDE047" stroke="#EAB308" stroke-width="3" opacity="0.85"/>
        <ellipse cx="126" cy="98" rx="14" ry="12" fill="#FDE047" stroke="#EAB308" stroke-width="3" opacity="0.85"/>
        <line x1="60" y1="84" x2="60" y2="145" stroke="#1E40AF" stroke-width="4"/>
        <line x1="100" y1="84" x2="100" y2="145" stroke="#1E40AF" stroke-width="4"/>
      </svg>''',
    ),
  ];
}
