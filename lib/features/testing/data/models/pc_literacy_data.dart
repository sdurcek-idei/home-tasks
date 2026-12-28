class PcQuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String tip;

  const PcQuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.tip,
  });
}

class PcLiteracyModule {
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final int rewardPoints;
  final String category; // 'safety' | 'shortcuts' | 'basics' | 'typing'
  final List<PcQuizQuestion> questions;
  final List<String> typingPrompts;

  const PcLiteracyModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.rewardPoints,
    required this.category,
    this.questions = const [],
    this.typingPrompts = const [],
  });
}

class PcLiteracyData {
  static const List<PcLiteracyModule> modules = [
    // 1. Internet Safety — Harry Potter (ported from app.js)
    PcLiteracyModule(
      id: 'pc_safety_hp',
      title: 'Kúzlo bezpečnosti na webe ⚡',
      subtitle: 'Rokfortský kvíz bezpečného internetu (5 scenárov)',
      emoji: '⚡',
      rewardPoints: 30,
      category: 'safety',
      questions: [
        PcQuizQuestion(
          question: "Vyskočí ti blikajúca správa: 'Vyhral si prútik zadarmo! Klikni sem!' Čo urobíš?",
          options: [
            'Rýchlo kliknem, aby mi nezmizol.',
            'Neklikám, okno zavriem a zavolám rodiča.',
          ],
          correctIndex: 1,
          tip: 'Darčeky zadarmo na internete bývajú pasce a vírusy. Vždy ich zatvor a povedz rodičom.',
        ),
        PcQuizQuestion(
          question: "Niekto na čete ti píše: 'Daj mi tvoje heslo do hry, pridám ti body.' Čo urobíš?",
          options: [
            'Svoje heslá nikomu neprezrádzam a poviem to dospelým.',
            'Napíšem mu heslo, aby som získal body.',
          ],
          correctIndex: 0,
          tip: 'Heslá sú tvoje tajné kúzlo. Nikdy ich neposielaj nikomu cudziemu.',
        ),
        PcQuizQuestion(
          question: 'Chceš stiahnuť novú hru a vidíš obrovské blikajúce tlačidlo DOWNLOAD. Čo urobíš?',
          options: [
            'Kliknem naň hneď bez pýtania.',
            'Zavolám rodiča, nech overí, či je stránka bezpečná.',
          ],
          correctIndex: 1,
          tip: 'Blikajúce tlačidlá Download často skrývajú reklamy alebo škodlivé programy.',
        ),
        PcQuizQuestion(
          question: 'Niekto ti na internete posiela nepekné alebo urážlivé správy. Ako zareaguješ?',
          options: [
            'Odpoviem mu rovnako nepekne.',
            'Neodpovedám, zablokujem ho a ukážem to rodičom.',
          ],
          correctIndex: 1,
          tip: 'Do hádok na internete sa nepúšťame. Vždy pomôže dospelý.',
        ),
        PcQuizQuestion(
          question: 'Chceš niekomu poslať fotku svojej tváre na čete. Je to bezpečné?',
          options: [
            'Len ak mi to dovolia rodičia.',
            'Áno, posielam fotky komukoľvek.',
          ],
          correctIndex: 0,
          tip: 'Tvoje fotky a adresa patria do tvojho súkromia. Vždy sa najprv opýtaj rodičov.',
        ),
      ],
    ),

    // 2. Internet Safety — Lilo & Stitch (ported from app.js)
    PcLiteracyModule(
      id: 'pc_safety_lilo',
      title: 'Galaktický bezpečnostný kvíz 🌺',
      subtitle: 'Stitchova ochrana na internete (5 scenárov)',
      emoji: '🌺',
      rewardPoints: 30,
      category: 'safety',
      questions: [
        PcQuizQuestion(
          question: "Vyskočí správa: 'Vyhral si zájazd na Havaj zadarmo! Klikni!' Čo urobí Stitch?",
          options: [
            'Rýchlo klikne a balí kufre.',
            'Zavrie to a povie to Lilo alebo rodičovi.',
          ],
          correctIndex: 1,
          tip: 'Galaktické reklamy sľubujú veľa, no v skutočnosti sú to pasce.',
        ),
        PcQuizQuestion(
          question: 'Niekto na internete sa ťa pýta, kde presne bývaš. Čo urobíš?',
          options: [
            'Nikdy cudziemu neprezrádzam svoju domácu adresu.',
            'Napíšem mu to, nech príde na návštevu.',
          ],
          correctIndex: 0,
          tip: 'Adresa a osobné údaje patria do súkromia rodiny (Ohany).',
        ),
        PcQuizQuestion(
          question: 'Stitch chce stiahnuť novú hru na tablet. Čo by mal urobiť ako prvé?',
          options: [
            'Nainštalovať to sám a hneď hrať.',
            'Vypýtať si súhlas rodiča na inštaláciu.',
          ],
          correctIndex: 1,
          tip: 'Neznáme aplikácie môžu obsahovať nevhodný obsah alebo poplatky.',
        ),
        PcQuizQuestion(
          question: 'Niekto ti píše, že Stitch je škaredý mimozemšťan. Čo urobíš?',
          options: [
            'Začnem mu nadávať aj ja.',
            'Ukončím konverzáciu a ukážem to rodičom.',
          ],
          correctIndex: 1,
          tip: 'Zablokuj urážlivých ľudí a nenechaj sa vtiahnuť do zlých rečí.',
        ),
        PcQuizQuestion(
          question: 'Webová stránka ťa pýta heslo na e-mail rodičov. Poskytneš ho?',
          options: [
            'Iba ak mi to rodičia výslovne povolia.',
            'Áno, aby som sa mohla registrovať.',
          ],
          correctIndex: 0,
          tip: 'Heslá rodičov patria rodičom. Nikdy ich nevpisuj na náhodné stránky.',
        ),
      ],
    ),

    // 3. Keyboard Shortcuts & Files Quiz
    PcLiteracyModule(
      id: 'pc_shortcuts_files',
      title: 'Klávesové skratky a súbory 📁',
      subtitle: 'Ctrl+C, Ctrl+V, Shift, priečinky a ukladanie (8 otázok)',
      emoji: '📁',
      rewardPoints: 35,
      category: 'shortcuts',
      questions: [
        PcQuizQuestion(
          question: 'Ktorou klávesou napíšeš JEDNO veľké písmeno (napr. na začiatku mena)?',
          options: ['Shift + písmeno', 'Backspace', 'Esc', 'Tab'],
          correctIndex: 0,
          tip: 'Podrž Shift a stlač písmeno — napíše sa veľké písmeno!',
        ),
        PcQuizQuestion(
          question: 'Čo urobí klávesová skratka Ctrl + C?',
          options: ['Vymaže celý dokument', 'Skopíruje označený text', 'Vypne počítač', 'Otvorí hru'],
          correctIndex: 1,
          tip: 'C ako Copy (kopírovať) — skopíruje označený text alebo obrázok.',
        ),
        PcQuizQuestion(
          question: 'Keď si text skopíruješ (Ctrl + C), ktorou skratkou ho vložíš na nové miesto?',
          options: ['Ctrl + V', 'Ctrl + X', 'Alt + F4', 'Enter'],
          correctIndex: 0,
          tip: 'Ctrl + V (Paste) vloží to, čo máš skopírované.',
        ),
        PcQuizQuestion(
          question: 'Omylom si zmazal/a peknú vetu! Ktorou skratkou vrátiš posledný krok späť?',
          options: ['Ctrl + P', 'Ctrl + Z', 'Shift + Enter', 'Delete'],
          correctIndex: 1,
          tip: 'Ctrl + Z je čarovný krok späť (Undo)!',
        ),
        PcQuizQuestion(
          question: 'Ktorá klávesa urobí medzeru medzi dvoma slovami?',
          options: ['Enter', 'Medzerník (najdlhšia klávesa dole)', 'Caps Lock', 'Shift'],
          correctIndex: 1,
          tip: 'Medzerník (Spacebar) oddeľuje slová vo vete.',
        ),
        PcQuizQuestion(
          question: 'Ktorou klávesou vymažeš posledné napísané písmeno (doľava)?',
          options: ['Backspace (šípka doľava)', 'Shift', 'Ctrl', 'Medzerník'],
          correctIndex: 0,
          tip: 'Backspace maže znaky smerom dozadu (doľava od kurzora).',
        ),
        PcQuizQuestion(
          question: 'Do ktorého priečinka najlepšie uložíš súbor „dovolenka.jpg“?',
          options: ['Hudba', 'Obrázky / Fotky', 'Kôš', 'Kalkulačka'],
          correctIndex: 1,
          tip: 'Prípona .jpg alebo .png vždy znamená obrázok alebo fotku.',
        ),
        PcQuizQuestion(
          question: 'Čo urobí klávesa Enter pri písaní textu?',
          options: ['Presunie kurzor na nový riadok', 'Zväčší hlasitosť', 'Vypne obrazovku', 'Zmaže všetko'],
          correctIndex: 0,
          tip: 'Enter potvrdzuje príkaz alebo začne nový odsek/riadok.',
        ),
      ],
    ),

    // 4. Computer & Mouse Basics Quiz
    PcLiteracyModule(
      id: 'pc_basics_mouse',
      title: 'Základy počítača a myši 🖱️',
      subtitle: 'Klikanie, dvojklik, okná a starostlivosť o PC (6 otázok)',
      emoji: '🖱️',
      rewardPoints: 25,
      category: 'basics',
      questions: [
        PcQuizQuestion(
          question: 'Ako otvoríš priečinok alebo ikonu na pracovnej ploche počítača?',
          options: [
            'Dvojklikom ľavým tlačidlom myši',
            'Jedným klikom pravým tlačidlom',
            'Stlačením medzerníka',
          ],
          correctIndex: 0,
          tip: 'Rýchly dvojklik ľavým tlačidlom otvorí priečinok alebo program.',
        ),
        PcQuizQuestion(
          question: 'Na čo slúži PRAVÉ tlačidlo myši?',
          options: [
            'Otvorí ponuku možností (kopírovať, premenovať, zmazať)',
            'Vypne Wi-Fi',
            'Píše písmená',
          ],
          correctIndex: 0,
          tip: 'Pravý klik vždy zobrazí kontextové menu s užitočnými príkazmi.',
        ),
        PcQuizQuestion(
          question: 'Čo znamená tlačidlo „X“ v pravom hornom rohu okna?',
          options: ['Zväčší okno', 'Zavrie okno', 'Uloží fotku'],
          correctIndex: 1,
          tip: 'Krížik (X) okno zatvorí, mínus (–) ho zmenší na lištu.',
        ),
        PcQuizQuestion(
          question: 'Je dobrý nápad položiť pohár vody alebo džúsu priamo vedľa klávesnice?',
          options: [
            'Áno, aby som nemusel/a vstávať.',
            'Nie, rozliata voda môže počítač alebo klávesnicu zničiť.',
          ],
          correctIndex: 1,
          tip: 'Elektronika a voda nie sú kamaráti – pitie patrí ďalej od notebooku a tabletu.',
        ),
        PcQuizQuestion(
          question: 'Ako sa posúvaš na dlhej webovej stránke hore a dole?',
          options: [
            'Kolieskom na myši alebo dvoma prstami na touchpade',
            'Vypnutím monitora',
            'Stláčaním Caps Lock',
          ],
          correctIndex: 0,
          tip: 'Koliesko myši (scroll) alebo dva prsty na touchpade posúvajú stránku plynule.',
        ),
        PcQuizQuestion(
          question: 'Čo urobíš, keď dopíšeš domácu úlohu alebo príbeh v počítači?',
          options: [
            'Hneď vytiahnem počítač zo zásuvky.',
            'Najprv súbor uložím (Ctrl + S alebo Uložiť).',
          ],
          correctIndex: 1,
          tip: 'Vždy ukladaj svoju prácu, aby si o ňu neprišiel/neprišla!',
        ),
      ],
    ),

    // 5. Typing Trainer Level 1: Short words
    PcLiteracyModule(
      id: 'pc_typing_lvl1',
      title: 'Klávesnica 1: Krátke slová ⌨️',
      subtitle: 'Precvič si presné písanie na klávesnici (8 slov)',
      emoji: '⌨️',
      rewardPoints: 30,
      category: 'typing',
      typingPrompts: [
        'pes',
        'dom',
        'les',
        'auto',
        'kniha',
        'strom',
        'skola',
        'rodina',
      ],
    ),

    // 6. Typing Trainer Level 2: Shift & Capital Letters
    PcLiteracyModule(
      id: 'pc_typing_lvl2',
      title: 'Klávesnica 2: Veľké písmená (Shift) ⇧',
      subtitle: 'Tréning klávesy Shift na menách a mestách (8 slov)',
      emoji: '⇧',
      rewardPoints: 40,
      category: 'typing',
      typingPrompts: [
        'Lili',
        'Julka',
        'Olivia',
        'Rokfort',
        'Stitch',
        'Minecraft',
        'Senec',
        'Slovensko',
      ],
    ),

    // 7. Typing Trainer Level 3: Full Sentences with Space & Period
    PcLiteracyModule(
      id: 'pc_typing_lvl3',
      title: 'Klávesnica 3: Celé vety s bodkou ✍️',
      subtitle: 'Shift + medzerník + bodka na konci vety (6 viet)',
      emoji: '✍️',
      rewardPoints: 50,
      category: 'typing',
      typingPrompts: [
        'Mam rad knihy.',
        'Heslo nikomu nedam.',
        'Dnes som citala.',
        'Viem pracovat na PC.',
        'Ukladam si pracu.',
        'Bezpecny internet je super.',
      ],
    ),
  ];
}
