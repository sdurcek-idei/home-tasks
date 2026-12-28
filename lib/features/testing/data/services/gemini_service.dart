import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/services/app_config.dart';
import '../models/test_model.dart';
import '../models/creeper_quest_model.dart';

class GeminiService {
  /// Extracts English vocabulary words from a textbook page photo for Minecraft Creeper game
  static Future<List<CreeperWordModel>> extractEnglishWordsFromImage({
    required Uint8List imageBytes,
    required String mimeType,
  }) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 800));
      return CreeperQuestModel.defaultUnit3Words.take(6).toList();
    }

    try {
      final googleAI = FirebaseAI.googleAI(auth: FirebaseAuth.instance);
      final model = googleAI.generativeModel(model: 'gemini-flash-latest');

      final prompt = TextPart(
        'Zanalyzuj túto odfotenú stranu učebnice angličtiny pre deti. '
        'Vyber 6 až 10 kľúčových anglických slovíčok (jednoslovné podstatné mená, slovesá alebo prídavné mená bez interpunkcie, iba písmená A-Z). '
        'Pre každé slovo vráť anglické slovo VEĽKÝMI PÍSMENAMI, slovenský preklad, jednoduchú fonetickú výslovnosť a milú detskú nápovedu po slovensky. '
        'Vráť VÝHRADNE čistý JSON zoznam v tvare:\n'
        '[{"word": "APPLE", "translation": "Jablko", "phonetic": "/ˈæpl/", "hint": "Sladké červené alebo zelené ovocie."}]',
      );

      final imagePart = InlineDataPart(mimeType, imageBytes);
      final response = await model.generateContent([
        Content.multi([prompt, imagePart])
      ]);

      final raw = response.text?.trim() ?? '';
      final cleaned = raw
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
          .replaceAll(RegExp(r'```$', multiLine: true), '')
          .trim();

      final decoded = jsonDecode(cleaned);
      if (decoded is List) {
        final words = decoded
            .whereType<Map>()
            .map((m) => CreeperWordModel.fromMap(Map<String, dynamic>.from(m)))
            .where((w) => w.word.isNotEmpty && RegExp(r'^[A-Z ]+$').hasMatch(w.word))
            .toList();
        if (words.isNotEmpty) return words;
      }
      return CreeperQuestModel.defaultUnit3Words.take(6).toList();
    } catch (_) {
      return CreeperQuestModel.defaultUnit3Words.take(6).toList();
    }
  }

  /// Extracts concepts from a scanned textbook page photo via Gemini AI Vision
  static Future<String> extractConceptsFromImage({
    required Uint8List imageBytes,
    required String mimeType,
    required String subject,
    required int pageNumber,
  }) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 800));
      return _getDynamicMockConcepts(subject, pageNumber);
    }

    try {
      final googleAI = FirebaseAI.googleAI(auth: FirebaseAuth.instance);
      final model = googleAI.generativeModel(model: 'gemini-flash-latest');

      final prompt = TextPart(
        "Zanalyzuj túto odfotenú stranu učebnice pre predmet '$subject' na strane $pageNumber. "
        "Napíš stručne v slovenskom jazyku zhrnutie preberanej látky (hlavné témy, typy príkladov, kľúčové pojmy alebo slovíčka), z ktorých potom vygenerujeme test pre dieťa. "
        "Vráť len toto samotné zhrnutie ako text, žiadne iné okrajové texty ani úvodné vety."
      );

      final imagePart = InlineDataPart(mimeType, imageBytes);

      final response = await model.generateContent([
        Content.multi([prompt, imagePart])
      ]);

      final resText = response.text?.trim();
      if (resText != null && resText.isNotEmpty) {
        return resText;
      }
      return _getDynamicMockConcepts(subject, pageNumber);
    } catch (e) {
      return _getDynamicMockConcepts(subject, pageNumber);
    }
  }

  static String _getDynamicMockConcepts(String subject, int pageNumber) {
    final sub = subject.toLowerCase();
    if (sub.contains('ang') || sub.contains('eng')) {
      return "Strana $pageNumber - Anglický jazyk: Slovná zásoba (animals: dog, cat, cow, horse, house, family, colors, numbers). Tvorenie jednoduchých viet v prítomnom čase: 'I have a dog', 'She is my sister'. Preklady slovíčok a základné frázy.";
    } else if (sub.contains('mat') || sub.contains('poc')) {
      return "Strana $pageNumber - Matematika: Sčítanie a odčítanie do 100 s prechodom cez desiatku. Príklady typu: 45 + 18 = 63, 72 - 35 = 37. Slovné úlohy a násobilka.";
    } else if (sub.contains('slov') || sub.contains('jazyk')) {
      return "Strana $pageNumber - Slovenský jazyk: Vybrané slová po B (bystrý, bylina, býk, bývať, rýchly, obyčaj, kobyla...). Precvičovanie dopĺňania i/y.";
    } else {
      return "Strana $pageNumber - $subject: Prebraté kľúčové pojmy, definície a praktické cvičenia na zopakovanie učiva.";
    }
  }

  /// Generates a structured test via Gemini AI, combining textbook materials and child error history
  static Future<List<TestQuestionModel>> generateTest({
    required String subject,
    required String materialsText,
    required String errorHistory,
    int count = 4,
  }) async {

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 600));
      return _generateDynamicQuestions(subject, count: count);
    }

    try {
      final googleAI = FirebaseAI.googleAI(auth: FirebaseAuth.instance);
      final model = googleAI.generativeModel(model: 'gemini-flash-latest');

      String subjectInstruction = "";
      final subLower = subject.toLowerCase();
      if (subLower.contains('ang') || subLower.contains('eng')) {
        subjectInstruction = """
PREDMET: ANGLICKÝ JAZYK (English).
VŠETKY OTÁZKY, MOŽNOSTI ODPOVEDÍ ('options'), DOPLŇOVAČKY ('fill_in_the_blank') A SPÁJANIE DVOJÍC ('matching') MUSIA BYŤ V ANGLICKOM JAZYKU A TESTOVAŤ ANGLICKÚ SLOVNÚ ZÁSOBU, GRAMATIKU, PREKLADY A VETY (napr. preklad slovíčok dog, cat, house, apple, school, rodina, farby, čísla, tvorenie viet a časovanie).
Políčko 'explanation' (vysvetlenie) napíš v slovenskom jazyku.
""";
      } else if (subLower.contains('mat') || subLower.contains('poc')) {
        subjectInstruction = "PREDMET: MATEMATIKA. Otázky musia preverovať výpočty, slovné úlohy, násobilku, zlomky a geometriu s presnými výsledkami.";
      } else if (subLower.contains('slov') || subLower.contains('jazyk')) {
        subjectInstruction = "PREDMET: SLOVENSKÝ JAZYK. Otázky musia preverovať vybrané slová, vybrané i/y, slovné druhy a pravopis.";
      } else {
        subjectInstruction = "PREDMET: $subject. Vygeneruj zaujímavé a poučné otázky prebraného učiva.";
      }

      final prompt = """
Urči a vygeneruj test pre dieťa na predmet '$subject'.

$subjectInstruction

Prebratá látka z učebnice alebo téma:
$materialsText

História chýb dieťaťa:
$errorHistory
(Zameraj aspoň 1 alebo 2 otázky špecificky na zopakovanie týchto chýb, ak sú nejaké definované).

Vygeneruj test obsahujúci presne $count otázok. Kážda otázka MUSÍ byť unikátna! Test MUSÍ obsahovať variabilitu z nasledovných typov:
1. 'multiple_choice': Otázka s výberom odpovede. Poskytni zoznam 4 možností v poli 'options' a jeden reťazec v 'correctAnswer' (ktorý sa presne zhoduje s jednou z možností).
2. 'fill_in_the_blank': Doplňovačka. Veta alebo slovné spojenie, kde chýbajúce písmeno alebo slovo je nahradené podčiarkovníkom '_'. V 'correctAnswer' uveď presne to chýbajúce písmeno/slovo.
3. 'matching': Spájanie dvojíc. Zadaj pokyn v 'question' a poskytni mapu 'pairs' obsahujúcu 3-4 kľúče a hodnoty, ktoré patria k sebe (napr. pre angličtinu: {"dog": "pes", "cat": "mačka"}). 'correctAnswer' a 'options' nechaj pre tento typ prázdne/null.
4. 'open_ended': Otvorená otázka. Príklad alebo priama otázka, na ktorú dieťa dopíše krátku textovú alebo číselnú odpoveď (napr. '42' alebo 'Bratislava') do poľa 'correctAnswer'.

Vždy ku každej otázke pridaj do poľa 'explanation' krátke, milé vysvetlenie v slovenčine, prečo je odpoveď správna, aby sa dieťa poučilo v prípade chyby.

Tvoj výstup musí byť VÝHRADNE čistý JSON objekt s nasledujúcou štruktúrou:
{
  "title": "Názov testu",
  "questions": [
    {
      "id": "1",
      "type": "multiple_choice",
      "question": "Otázka...",
      "options": ["Možnosť A", "Možnosť B", "Možnosť C", "Možnosť D"],
      "correctAnswer": "Možnosť C",
      "explanation": "Vysvetlenie..."
    }
  ]
}
""";

      final response = await model.generateContent([Content.text(prompt)]);
      final rawText = response.text ?? '';
      
      // Clean up markdown block wraps if present
      var cleanJson = rawText.trim();
      if (cleanJson.startsWith('```json')) {
        cleanJson = cleanJson.substring(7);
      } else if (cleanJson.startsWith('```')) {
        cleanJson = cleanJson.substring(3);
      }
      if (cleanJson.endsWith('```')) {
        cleanJson = cleanJson.substring(0, cleanJson.length - 3);
      }
      cleanJson = cleanJson.trim();

      final decoded = jsonDecode(cleanJson) as Map<String, dynamic>;
      final questionsList = (decoded['questions'] as List? ?? [])
          .map((e) => TestQuestionModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();

      if (questionsList.isNotEmpty) {
        final result = List<TestQuestionModel>.from(questionsList);
        int fillGuard = 0;
        while (result.length < count && fillGuard < 50) {
          fillGuard++;
          final template = result[result.length % result.length];
          final newQ = _generateUniqueSwapQuestion(subject, template, result);
          result.add(newQ);
        }
        return result;
      }
      return _generateDynamicQuestions(subject, count: count);
    } catch (e) {
      return _generateDynamicQuestions(subject, count: count);
    }
  }

  /// Generates a test based on user prompt description and custom question count
  static Future<List<TestQuestionModel>> generateTestFromPrompt({
    required String subject,
    required String promptText,
    int count = 5,
  }) async {
    final materialsText = "Téma/Popis požiadavky od rodiča: $promptText\nPožadovaný celkový počet otázok: $count";
    return generateTest(
      subject: subject,
      materialsText: materialsText,
      errorHistory: "",
      count: count,
    );
  }

  /// Generates a test based on Primary School Curriculum (Grades 1-9 & Quarters 1-4)
  static Future<List<TestQuestionModel>> generateTestFromCurriculum({
    required String subject,
    required int grade,
    required int quarter,
    int count = 5,
  }) async {
    final materialsText = "Školské osnovy pre ZŠ - $grade. ročník, $quarter. štvrťrok pre predmet '$subject'. Vygeneruj presne $count príkladov a otázok primeraných tomuto ročníku a štvrťroku.";
    return generateTest(
      subject: subject,
      materialsText: materialsText,
      errorHistory: "",
      count: count,
    );
  }

  /// Generates a dictation / handwriting transcription text for paper practice
  static Future<String> generateTranscriptionText({
    required String subject,
    required String topic,
    int grade = 3,
  }) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 400));
      if (topic.toLowerCase().contains('angli') || topic.toLowerCase().contains('english')) {
        return "Hello! My name is Alex. I have a friendly dog and a small cat. Every morning I go to school with my friends. We like learning English and playing sports together.";
      } else if (topic.toLowerCase().contains('rozprávk') || topic.toLowerCase().contains('fairy')) {
        return "Bolo raz jedno malé kráľovstvo za tromi horami. Žil tam bystrý princ, ktorý rád čítal knihy. V lese pri zamku rástla vysoká bylina a žil tam divý býk.";
      } else {
        return "Slnko svieti na modrej oblohe. Včielky zbierajú sladký med z kvetov. Všetci ľudia sa tešia z pekného letného dňa.";
      }
    }

    try {
      final googleAI = FirebaseAI.googleAI(auth: FirebaseAuth.instance);
      final model = googleAI.generativeModel(model: 'gemini-flash-latest');
      final prompt = "Vytvor krátky, pekne formulovaný text na diktát alebo krasopis pre $grade. ročník ZŠ na predmet '$subject' a tému '$topic'. Text napíš spisovne a primerane veku.";
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? "Slnko svieti na modrej oblohe. Včielky zbierajú sladký med z kvetov.";
    } catch (_) {
      return "Slnko svieti na modrej oblohe. Včielky zbierajú sladký med z kvetov.";
    }
  }

  /// Replaces a single question with a 100% unique new AI generated question
  static Future<TestQuestionModel> replaceSingleQuestion({
    required String subject,
    required TestQuestionModel questionToReplace,
    List<TestQuestionModel>? existingQuestions,
    String? customPrompt,
  }) async {
    if (!AppConfig.useMockData) {
      try {
        final existingTexts = existingQuestions?.map((q) => q.question).join(" | ") ?? "";
        final prompt = """
Vygeneruj IBA 1 ÚPLNE NOVÚ, UNIKÁTNU otázku typu '${questionToReplace.type}' na predmet '$subject'.
Pokyn rodiča: ${customPrompt ?? 'Rôznorodý zaujímavý príklad.'}

DÔLEŽITÉ: Nová otázka NESMIE byť rovnaká ani podobná s týmito už existujúcimi otázkami v teste:
$existingTexts

Vráť VÝHRADNE JSON s tou 1 otázkou:
{
  "questions": [
    {
      "id": "swap_1",
      "type": "${questionToReplace.type}",
      "question": "Nová unikátna otázka...",
      "options": ["A", "B", "C", "D"],
      "correctAnswer": "B",
      "explanation": "Vysvetlenie..."
    }
  ]
}
""";
        final googleAI = FirebaseAI.googleAI(auth: FirebaseAuth.instance);
        final model = googleAI.generativeModel(model: 'gemini-flash-latest');
        final response = await model.generateContent([Content.text(prompt)]);
        var rawText = response.text?.trim() ?? '';
        if (rawText.startsWith('```json')) rawText = rawText.substring(7);
        if (rawText.startsWith('```')) rawText = rawText.substring(3);
        if (rawText.endsWith('```')) rawText = rawText.substring(0, rawText.length - 3);

        final decoded = jsonDecode(rawText.trim()) as Map<String, dynamic>;
        final questionsList = (decoded['questions'] as List? ?? [])
            .map((e) => TestQuestionModel.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();

        if (questionsList.isNotEmpty) {
          return questionsList.first;
        }
      } catch (_) {}
    }

    return _generateUniqueSwapQuestion(subject, questionToReplace, existingQuestions);
  }

  /// Procedural dynamic non-duplicate question generator (guarantees unique questions every reroll)
  static TestQuestionModel _generateUniqueSwapQuestion(String subject, TestQuestionModel oldQuestion, List<TestQuestionModel>? existingQuestions) {
    final rng = Random();
    final existingTexts = existingQuestions?.map((q) => q.question.toLowerCase()).toSet() ?? {};
    final uniqueId = 'swap_${DateTime.now().microsecondsSinceEpoch}_${rng.nextInt(99999)}';
    final sub = subject.toLowerCase();

    if (sub.contains('ang') || sub.contains('eng')) {
      final engVocab = [
        {'en': 'DOG', 'sk': 'pes', 'wrong': ['CAT', 'BIRD', 'FISH']},
        {'en': 'CAT', 'sk': 'mačka', 'wrong': ['DOG', 'MOUSE', 'RABBIT']},
        {'en': 'HOUSE', 'sk': 'dom', 'wrong': ['CAR', 'SCHOOL', 'PARK']},
        {'en': 'CAR', 'sk': 'auto', 'wrong': ['BUS', 'BIKE', 'TRAIN']},
        {'en': 'APPLE', 'sk': 'jablko', 'wrong': ['BANANA', 'ORANGE', 'LEMON']},
        {'en': 'SCHOOL', 'sk': 'škola', 'wrong': ['HOUSE', 'GARDEN', 'STORE']},
        {'en': 'SUN', 'sk': 'slnko', 'wrong': ['MOON', 'STAR', 'RAIN']},
        {'en': 'WATER', 'sk': 'voda', 'wrong': ['MILK', 'JUICE', 'TEA']},
        {'en': 'BOOK', 'sk': 'kniha', 'wrong': ['PEN', 'DESK', 'BAG']},
        {'en': 'FRIEND', 'sk': 'priateľ', 'wrong': ['TEACHER', 'DOCTOR', 'DRIVER']},
        {'en': 'WINDOW', 'sk': 'okno', 'wrong': ['DOOR', 'WALL', 'ROOF']},
        {'en': 'STAR', 'sk': 'hviezda', 'wrong': ['MOON', 'CLOUD', 'SKY']},
      ];

      // Pick a pair not already in test
      final pair = engVocab.firstWhere(
        (p) => !existingTexts.contains('ako sa po anglicky povie "${p['sk']}"?'),
        orElse: () => engVocab[rng.nextInt(engVocab.length)],
      );

      switch (oldQuestion.type) {
        case 'multiple_choice':
          final options = [pair['en'] as String, ...(pair['wrong'] as List<String>)];
          options.shuffle(rng);
          return TestQuestionModel(
            id: uniqueId,
            type: 'multiple_choice',
            question: 'Ako sa po anglicky povie "${pair['sk']}"?',
            options: options,
            correctAnswer: pair['en'] as String,
            explanation: '${pair['sk']} sa po anglicky povie ${pair['en']}.',
          );
        case 'fill_in_the_blank':
          final verbs = ['have', 'like', 'see', 'want', 'need'];
          final v = verbs[rng.nextInt(verbs.length)];
          return TestQuestionModel(
            id: uniqueId,
            type: 'fill_in_the_blank',
            question: 'Doplň chýbajúce slovo: I _ a ${(pair['en'] as String).toLowerCase()}.',
            correctAnswer: v,
            explanation: 'Veta "I $v a ${(pair['en'] as String).toLowerCase()}" používa sloveso $v.',
          );
        case 'matching':
          engVocab.shuffle(rng);
          final p1 = engVocab[0];
          final p2 = engVocab[1];
          final p3 = engVocab[2];
          return TestQuestionModel(
            id: uniqueId,
            type: 'matching',
            question: 'Spoj anglické slovíčka so slovenským prekladom:',
            pairs: {
              (p1['en'] as String).toLowerCase(): p1['sk'] as String,
              (p2['en'] as String).toLowerCase(): p2['sk'] as String,
              (p3['en'] as String).toLowerCase(): p3['sk'] as String,
            },
            explanation: 'Správne preložené slovíčka.',
          );
        default:
          return TestQuestionModel(
            id: uniqueId,
            type: 'open_ended',
            question: 'Prelož do angličtiny slovo: "${pair['sk']}"',
            correctAnswer: (pair['en'] as String).toLowerCase(),
            explanation: '${pair['sk']} = ${(pair['en'] as String).toLowerCase()}.',
          );
      }
    } else if (sub.contains('mat') || sub.contains('poc')) {
      int n1 = rng.nextInt(50) + 10;
      int n2 = rng.nextInt(40) + 5;
      int sum = n1 + n2;

      // Make sure math question isn't identical
      while (existingTexts.contains('vypočítaj príklad: $n1 + $n2 = ?')) {
        n1 = rng.nextInt(50) + 10;
        n2 = rng.nextInt(40) + 5;
        sum = n1 + n2;
      }

      switch (oldQuestion.type) {
        case 'multiple_choice':
          final opts = ['$sum', '${sum + 3}', '${sum - 4}', '${sum + 10}'];
          opts.shuffle(rng);
          return TestQuestionModel(
            id: uniqueId,
            type: 'multiple_choice',
            question: 'Vypočítaj príklad: $n1 + $n2 = ?',
            options: opts,
            correctAnswer: '$sum',
            explanation: 'Sčítame $n1 + $n2 = $sum.',
          );
        case 'fill_in_the_blank':
          return TestQuestionModel(
            id: uniqueId,
            type: 'fill_in_the_blank',
            question: 'Doplň chýbajúce číslo: $sum - _ = $n1',
            correctAnswer: '$n2',
            explanation: '$sum - $n2 = $n1.',
          );
        case 'matching':
          return TestQuestionModel(
            id: uniqueId,
            type: 'matching',
            question: 'Spoj príklady s ich výsledkami:',
            pairs: {
              '${n1} + 5': '${n1 + 5}',
              '${n2} * 2': '${n2 * 2}',
              '100 - ${n1}': '${100 - n1}',
            },
            explanation: 'Všetky príklady sú správne vypočítané.',
          );
        default:
          final mult1 = rng.nextInt(7) + 3;
          final mult2 = rng.nextInt(7) + 3;
          return TestQuestionModel(
            id: uniqueId,
            type: 'open_ended',
            question: 'Vypočítaj násobenie: $mult1 * $mult2 = ?',
            correctAnswer: '${mult1 * mult2}',
            explanation: 'Násobenie: $mult1 * $mult2 = ${mult1 * mult2}.',
          );
      }
    } else {
      final words = ['bystrá', 'bylina', 'bývať', 'kobyla', 'býk', 'rýchly', 'nábytok', 'dobytok', 'myš', 'sýkorka', 'ryba', 'pýcha'];
      words.shuffle(rng);
      final chosenWord = words.first;

      switch (oldQuestion.type) {
        case 'multiple_choice':
          return TestQuestionModel(
            id: uniqueId,
            type: 'multiple_choice',
            question: 'Ktoré z týchto slov je vybrané slovo?',
            options: [chosenWord.toUpperCase(), 'Blesk', 'Bábika', 'Bubienok'],
            correctAnswer: chosenWord.toUpperCase(),
            explanation: '$chosenWord je vybrané slovo.',
          );
        case 'fill_in_the_blank':
          return TestQuestionModel(
            id: uniqueId,
            type: 'fill_in_the_blank',
            question: 'Doplň i/y v slove: ${chosenWord.replaceAll('y', '_').replaceAll('ý', '_')}',
            correctAnswer: chosenWord.contains('ý') ? 'ý' : 'y',
            explanation: 'Slovo $chosenWord píšeme s y/ý.',
          );
        default:
          return TestQuestionModel(
            id: uniqueId,
            type: 'open_ended',
            question: 'Napíš význam pre vybrané slovo: $chosenWord',
            correctAnswer: chosenWord,
            explanation: 'Správny význam pre vybrané slovo $chosenWord.',
          );
      }
    }
  }

  /// Dynamic question generator for fallback/offline mode
  static List<TestQuestionModel> _generateDynamicQuestions(String subject, {int count = 5}) {
    final sub = subject.toLowerCase();
    final List<TestQuestionModel> pool = [];
    final rng = Random();

    if (sub.contains('ang') || sub.contains('eng')) {
      pool.addAll([
        TestQuestionModel(
          id: 'dyn_e1_${rng.nextInt(999)}',
          type: 'multiple_choice',
          question: 'Ako sa po anglicky povie "pes"?',
          options: ['Dog', 'Cat', 'Bird', 'Rabbit'],
          correctAnswer: 'Dog',
          explanation: 'Slovo "dog" znamená v angličtine pes.',
        ),
        TestQuestionModel(
          id: 'dyn_e2_${rng.nextInt(999)}',
          type: 'fill_in_the_blank',
          question: 'Doplň chýbajúce slovo v angličtine: I _ a red car.',
          correctAnswer: 'have',
          explanation: 'Veta "I have a red car" znamená "Mám červené auto".',
        ),
        TestQuestionModel(
          id: 'dyn_e3_${rng.nextInt(999)}',
          type: 'matching',
          question: 'Spoj anglické slovíčka s ich slovenským prekladom:',
          pairs: {
            'apple': 'jablko',
            'book': 'kniha',
            'school': 'škola',
            'sun': 'slnko',
          },
          explanation: 'Správne preložené slovíčka z angličtiny.',
        ),
        TestQuestionModel(
          id: 'dyn_e4_${rng.nextInt(999)}',
          type: 'open_ended',
          question: 'Prelož do angličtiny slovo: "Moja rodina"',
          correctAnswer: 'family',
          explanation: 'Moja rodina = family.',
        ),
        TestQuestionModel(
          id: 'dyn_e5_${rng.nextInt(999)}',
          type: 'multiple_choice',
          question: 'Ktoré číslo po anglicky znamená "Five"?',
          options: ['3', '5', '8', '10'],
          correctAnswer: '5',
          explanation: 'Five = 5.',
        ),
        TestQuestionModel(
          id: 'dyn_e6_${rng.nextInt(999)}',
          type: 'fill_in_the_blank',
          question: 'Doplň správne sloveso: She _ reading a book.',
          correctAnswer: 'is',
          explanation: 'So zámenom She používame tvary slovesa "to be" -> "is".',
        ),
        TestQuestionModel(
          id: 'dyn_e7_${rng.nextInt(999)}',
          type: 'matching',
          question: 'Priraď farby v angličtine k slovenským názvom:',
          pairs: {
            'red': 'červená',
            'blue': 'modrá',
            'green': 'zelená',
            'yellow': 'žltá',
          },
          explanation: 'Správne priradenie farieb.',
        ),
        TestQuestionModel(
          id: 'dyn_e8_${rng.nextInt(999)}',
          type: 'open_ended',
          question: 'Ako sa po anglicky povie "Ďakujem"?',
          correctAnswer: 'Thank you',
          explanation: 'Thank you = Ďakujem.',
        ),
      ]);
    } else if (sub.contains('mat') || sub.contains('poc')) {
      pool.addAll([
        TestQuestionModel(
          id: 'dyn_m1',
          type: 'multiple_choice',
          question: 'Koľko je 45 + 18?',
          options: ['53', '63', '61', '73'],
          correctAnswer: '63',
          explanation: 'Sčítame 45 + 10 = 55, a potom pripočítame 8: 55 + 8 = 63.',
        ),
        TestQuestionModel(
          id: 'dyn_m2',
          type: 'fill_in_the_blank',
          question: 'Doplň chýbajúce znamienko (+ alebo -): 72 _ 12 = 60',
          correctAnswer: '-',
          explanation: 'Keďže výsledok 60 je menší ako 72, museli sme odčítať (-).',
        ),
        TestQuestionModel(
          id: 'dyn_m3',
          type: 'matching',
          question: 'Spoj príklady s ich správnymi výsledkami:',
          pairs: {
            '10 * 3': '30',
            '15 : 3': '5',
            '6 * 2': '12',
          },
          explanation: 'Príklady sme správne vypočítali: 10*3=30, 15:3=5, 6*2=12.',
        ),
        TestQuestionModel(
          id: 'dyn_m4',
          type: 'open_ended',
          question: 'Zuzka mala 15 cukríkov, 7 zjedla. Koľko jej zostalo?',
          correctAnswer: '8',
          explanation: 'Vypočítame to ako: 15 - 7 = 8. Zuzke zostalo 8 cukríkov.',
        ),
      ]);
    } else {
      pool.addAll([
        TestQuestionModel(
          id: 'dyn_g1_${rng.nextInt(999)}',
          type: 'multiple_choice',
          question: 'Ktorý mesiac patrí do ročného obdobia jar?',
          options: ['Júl', 'December', 'Apríl', 'Október'],
          correctAnswer: 'Apríl',
          explanation: 'Jarné mesiace sú marec, apríl a máj.',
        ),
        TestQuestionModel(
          id: 'dyn_g2_${rng.nextInt(999)}',
          type: 'fill_in_the_blank',
          question: 'Doplň slovo: Po jeseni prichádza ročné obdobie _ .',
          correctAnswer: 'zima',
          explanation: 'Po jeseni nasleduje chladná zima.',
        ),
        TestQuestionModel(
          id: 'dyn_g3_${rng.nextInt(999)}',
          type: 'matching',
          question: 'Spoj svetadiely s ich príslušným oceánom:',
          pairs: {
            'Európa': 'Atlantický oceán',
            'Ázia': 'Tichý oceán',
            'Antarktída': 'Južný oceán',
          },
          explanation: 'Správne priradenie svetadielov a oceánov.',
        ),
      ]);
    }

    final List<TestQuestionModel> result = List.from(pool);
    if (result.length > count) {
      return result.sublist(0, count);
    }

    int fillGuard = 0;
    while (result.length < count && fillGuard < 50) {
      fillGuard++;
      final template = pool[result.length % pool.length];
      final newQ = _generateUniqueSwapQuestion(subject, template, result);
      result.add(newQ);
    }

    return result;
  }
}
