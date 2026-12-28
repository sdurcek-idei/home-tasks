import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/colors.dart';
import 'core/services/app_config.dart';
import 'core/services/notification_service.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/language_provider.dart';

import 'core/services/widget_service.dart';

import 'features/auth/data/datasources/auth_service.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/family_login_screen.dart';

import 'features/parent/presentation/screens/parent_dashboard.dart';
import 'features/child/presentation/screens/child_dashboard.dart';

import 'features/tasks/data/datasources/database_service.dart';
import 'features/tasks/data/repositories/task_repository_impl.dart';
import 'features/tasks/presentation/providers/task_provider.dart';
import 'features/rewards/data/datasources/rewards_service.dart';
import 'features/rewards/data/repositories/rewards_repository_impl.dart';
import 'features/rewards/presentation/providers/rewards_provider.dart';
import 'features/book_diary/data/datasources/book_diary_service.dart';
import 'features/book_diary/data/repositories/book_diary_repository_impl.dart';
import 'features/book_diary/presentation/providers/book_diary_provider.dart';
import 'features/testing/presentation/providers/textbook_provider.dart';
import 'features/exercise/data/datasources/exercise_service.dart';
import 'features/exercise/data/repositories/exercise_repository_impl.dart';
import 'features/exercise/presentation/providers/exercise_provider.dart';
import 'features/testing/presentation/providers/test_provider.dart';
import 'features/testing/presentation/providers/creeper_provider.dart';
import 'features/ai_agent/presentation/providers/ai_agent_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      final double shortestSide = MediaQueryData.fromView(PlatformDispatcher.instance.views.first).size.shortestSide;
      if (shortestSide < 600) {
        // Lock to portrait on phones
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
      } else {
        // Allow all orientations on tablets
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      }
    } catch (e) {
      // Fallback
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  // Load app mode preference
  try {
    final prefs = await SharedPreferences.getInstance();
    final useMock = prefs.getBool('use_mock_data') ?? false;
    AppConfig.useMockData = useMock;
  } catch (e) {
    debugPrint("Failed to load shared preferences: $e");
    AppConfig.useMockData = false;
  }

  // Initialize Firebase if not running in Mock Mode
  if (!AppConfig.useMockData) {
    try {
      if (Firebase.apps.isEmpty) {
        if (kIsWeb) {
          await Firebase.initializeApp(
            options: const FirebaseOptions(
              apiKey: 'AIzaSyAGA-wVnxh7j2ZSM_UBOmeaBB_XaMIBTtg',
              appId: '1:610139372215:android:da066812a4ba0f13c02b32',
              messagingSenderId: '610139372215',
              projectId: 'home-duties-66517',
              authDomain: 'home-duties-66517.firebaseapp.com',
              storageBucket: 'home-duties-66517.firebasestorage.app',
            ),
          );
        } else {
          await Firebase.initializeApp();
        }
      }
    } catch (e) {
      debugPrint("Firebase initialization failed. Falling back to local Mock Mode for this session: $e");
      AppConfig.useMockData = true;
    }
  }

  // Set up singletons/datasources
  final authService = AuthService();
  final databaseService = DatabaseService();
  final notificationService = NotificationService();
  final bookDiaryService = BookDiaryService();
  final exerciseService = ExerciseService();
  
  await notificationService.initialize();
  
  try {
    await WidgetService.initialize();
  } catch (e) {
    debugPrint("Failed to initialize WidgetService: $e");
  }

  // Set up repositories
  final authRepository = AuthRepositoryImpl(authService);
  final taskRepository = TaskRepositoryImpl(databaseService);
  final rewardsService = RewardsService();
  final rewardsRepository = RewardsRepositoryImpl(rewardsService);
  final bookDiaryRepository = BookDiaryRepositoryImpl(bookDiaryService);
  final exerciseRepository = ExerciseRepositoryImpl(exerciseService);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => TaskProvider(taskRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => RewardsProvider(rewardsRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => BookDiaryProvider(bookDiaryRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ExerciseProvider(exerciseRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => TextbookProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => TestProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => CreeperProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => AiAgentProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
        ),
        Provider.value(
          value: notificationService,
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    return MaterialApp(
      title: 'Rozdelovač Úloh',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.parentPrimary,
          brightness: Brightness.light,
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: Color(0xFFF8FAFC),
          iconTheme: IconThemeData(color: Color(0xFF0F172A)),
          titleTextStyle: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.parentPrimary,
          brightness: Brightness.dark,
          surface: const Color(0xFF0D0F18),
        ),
        scaffoldBackgroundColor: const Color(0xFF0D0F18),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: Color(0xFF0D0F18),
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF151828),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: const RootRouter(),
    );
  }
}

class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const FamilyLoginScreen();
    }

    if (user.isParent) {
      return const ParentDashboard();
    } else {
      return const ChildDashboard();
    }
  }
}

