# Home Tasks (Split Tasks Kids) — Kontext projektu pre pokračovanie na druhom počítači

Tento súbor slúži ako kompletný kontext pre vývojára aj AI asistenta pri pokračovaní v práci na inom počítači.

---

## 1. Základné údaje projektu
- **Názov balíka:** `split_tasks_kids`
- **Android Application ID:** `com.splittasks.kids.split_tasks_kids`
- **Flutter / Dart SDK:** Dart `^3.10.1`, Flutter `stable`, Java 17
- **Firebase projekt:** `home-duties-66517`
- **Firebase Android App ID:** `1:610139372215:android:da066812a4ba0f13c02b32`
- **Jazyk komunikácie a primárny jazyk UI:** Slovenčina (s podporou prepínania na Angličtinu cez `LanguageProvider`)
- **Rodinní testeri (Firebase App Distribution):**
  - `sdurcek@gmail.com`
  - `mirka.hurbanova@gmail.com`
  - `durcekovajulka@gmail.com`
  - `durcekovalili@gmail.com`

---

## 2. Dizajnový systém a prísne pravidlá UI/UX
1. **Glassmorphism + Tmavý/Svetlý režim:**
   - Celá aplikácia používa `ThemeProvider.isDarkMode`.
   - Všetky obrazovky, karty, spodné panely a dialógy musia byť plne čitateľné v Dark Mode (`#0F172A` / `#1E293B` + polopriehľadné biele okraje `Colors.white.withOpacity(0.14)`) aj v Light Mode.
2. **Profilové farby každého člena rodiny:**
   - V `lib/core/constants/colors.dart` je 6 paliet (`AppColors.themePalettes`: Emerald, Purple, Amber, Cyan, Violet, Blue).
   - **Nikdy nepoužívať staré hardcoded farby** (`AppColors.parentPrimary`, `AppColors.childPrimary`) tam, kde patrí profilová farba prihláseného používateľa alebo konkrétneho dieťaťa.
   - Vždy používať:
     - `AppColors.getThemeGradientByIndex(user.themeIndex, displayName: user.displayName, avatarUrl: user.avatarUrl)`
     - `AppColors.getThemeColorByIndex(user.themeIndex, displayName: user.displayName, avatarUrl: user.avatarUrl)`
3. **Navigácia a SafeArea:**
   - Spodná navigácia používa `FloatingIslandNavBar` (`lib/core/widgets/floating_island_nav_bar.dart`) s parametrom `activePillGradient` vo farbe profilu.
   - Pri `showModalBottomSheet` vždy používať `useSafeArea: true` a pridať `MediaQuery.of(context).padding.bottom` do spodného paddingu, aby sa tlačidlá neprekrývali s Android navigačnou lištou.

---

## 3. Architektúra a kľúčové moduly
- **Autentifikácia a profily (`lib/features/auth/`):**
  - `member_profile_screen.dart`: Úprava mena, PINu, avatara, jazyka, profilovej témy (`themeIndex`), štýlu widgetu (`priesvitne` / `biele` / `tmave`) a rodičovská správa členov domácnosti. Pri uložení synchronizuje štýl aj farbu profilu do Android widgetov.
- **Rodičovský dashboard (`lib/features/parent/presentation/screens/parent_dashboard.dart`):**
  - Záložky: Úlohy, Odmeny, Testy (`ParentTestingHub`), Čitateľský denník, Cvičenie.
  - Režimy dňa (Školský / Prázdniny / Choroba) sa nastavujú cez popup dialóg buď pre všetky deti naraz, alebo individuálne pre každé dieťa zvlášť.
- **Detský dashboard (`lib/features/child/presentation/screens/child_dashboard.dart`):**
  - Rovnaký moderný štýl ako rodič, ale len s funkciami pre dieťa, bez duplicitných kariet s bodmi.
  - V hornej lište má prepínač témy (☀️/🌙) a ikonu nastavení profilu.
- **Úlohy (`lib/features/tasks/presentation/widgets/tasks_section_widget.dart`):**
  - Rozdelené na *Domácu výpomoc* (`duty`) a *Úlohy* (`chore`), s podporou foto-dôkazov a schvaľovania rodičom.
- **Odmeny (`lib/features/rewards/presentation/widgets/rewards_section_widget.dart`):**
  - Prepínanie *Odmeny za body* (jemne zelené pozadie kariet) a *Žiadosti* (jemne oranžové pozadie kariet).
  - Rodič má tlačidlo „🎁 Pridať odmenu“ a nemá zobrazené detské tlačidlá na prispievanie bodmi do spoločných odmien.
- **Testy & Učebnice (`lib/features/testing/`):**
  - AI generovanie testov a skenovanie strán učebníc cez Gemini (`firebase_ai`), ručný prepis / diktát s fotením a kreslením opráv (`PhotoGradingDialog`).
- **Android Home Screen Widgety:**
  - Synchronizácia: `lib/core/services/widget_service.dart` (posiela `widget_tasks_json`, `widget_children_names`, `widget_children_themes`, `widget_background_type`, `widget_theme_index`).
  - Natívny Kotlin kód: `android/app/src/main/kotlin/com/splittasks/kids/split_tasks_kids/` (`ParentWidgetProvider.kt`, `ParentWidgetFactory.kt`, `TodoWidgetProvider.kt`, `TodoWidgetFactory.kt`).
  - Drawables & Layouty: `android/app/src/main/res/drawable/widget_*.xml` a `res/layout/widget_*.xml` (podpora 3 štýlov pozadia: Priesvitné Glass, Tmavé, Biele + farebné záložky a prúžky podľa profilov detí).

---

## 4. Aktuálny stav (čo bolo naposledy urobené)
- Kompletná vizuálna revízia celej aplikácie (Rodič, Dieťa, Odmeny, Úlohy, Testy, Cvičenie, Čitateľský denník, Profil) do jednotného štýlu s profilovými farbami a Dark/Light módom.
- Modernizácia oboch Android widgetov na plochu vrátane 3 štýlov pozadia a profilových farieb.
- Nastavená bezdrôtová distribúcia cez Firebase App Distribution (`./distribute.sh` aj GitHub Actions workflow `.github/workflows/distribute.yml`).
- Zatiaľ nedoladené / odložené na neskôr: nová ikona aplikácie a úvodné pozadie načítania (`Icona.jpeg`, `Pozadie loadingu.jpeg` v koreňovom priečinku boli na žiadosť používateľa vrátené späť na pôvodné puzzle logo).

---

## 5. Návod pre druhý počítač (Setup & Distribúcia)

### Krok 1: Naklonovanie repozitára
```bash
git clone <URL_TVOJHO_REPOZITARA>
cd home-tasks
flutter pub get
```

### Krok 2: Dôležité – podpisovanie APK (aby nebolo treba apku odinštalovať)
Momentálne `android/app/build.gradle.kts` používa `debug` keystore (`~/.android/debug.keystore`).
- **Pre lokálny build na druhom PC:** Skopíruj si z prvého Macu súbor `~/.android/debug.keystore` na rovnaké miesto na druhom počítači.
- **Pre automatický GitHub Actions build:** Na prvom Macu spusti:
  ```bash
  base64 -i ~/.android/debug.keystore | pbcopy
  ```
  a výsledok vlož na GitHube do **Settings → Secrets and variables → Actions → New repository secret** s názvom `ANDROID_KEYSTORE_BASE64`.

### Krok 3: Odosielanie novej verzie rodine
- **Manuálne z počítača:**
  1. Raz sa prihlás: `firebase login`
  2. Spusti: `./distribute.sh "Popis noviniek v tejto verzii"`
- **Automaticky cez GitHub Actions (po každom `git push` na `main`):**
  1. Vo Firebase Console → Project Settings → Service accounts → **Generate new private key** (stiahne sa JSON súbor).
  2. Celý obsah tohto JSON súboru vlož na GitHube do Secrets pod názvom `FIREBASE_SERVICE_ACCOUNT`.
  3. Odvtedy každý `git push` na `main` automaticky spustí testy, skompiluje APK a rozošle aktualizáciu na e-maily celej rodine do *Firebase App Testera*.
