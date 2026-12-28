import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:split_tasks_kids/core/services/app_config.dart';
import 'package:split_tasks_kids/core/services/notification_service.dart';
import 'package:split_tasks_kids/core/providers/language_provider.dart';
import 'package:split_tasks_kids/features/auth/data/datasources/auth_service.dart';
import 'package:split_tasks_kids/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:split_tasks_kids/features/auth/presentation/providers/auth_provider.dart';
import 'package:split_tasks_kids/features/tasks/data/datasources/database_service.dart';
import 'package:split_tasks_kids/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:split_tasks_kids/features/tasks/presentation/providers/task_provider.dart';
import 'package:split_tasks_kids/core/providers/theme_provider.dart';
import 'package:split_tasks_kids/main.dart';

void main() {
  setUpAll(() {
    AppConfig.useMockData = true;
  });

  testWidgets('Split Tasks Kids login screen and language switcher smoke test', (WidgetTester tester) async {
    final authService = AuthService();
    final databaseService = DatabaseService();
    final notificationService = NotificationService();
    final authRepository = AuthRepositoryImpl(authService);
    final taskRepository = TaskRepositoryImpl(databaseService);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => TaskProvider(taskRepository),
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

    // 1. Initial State (Slovak locale default)
    expect(find.text('Rozdelovač Úloh'), findsOneWidget);
    expect(find.text('Vitaj späť'), findsOneWidget); // "Welcome Back" in Slovak
    expect(find.text('Welcome Back'), findsNothing);

    // 2. Switch Language to English
    final enButton = find.text('🇬🇧 EN');
    expect(enButton, findsOneWidget);
    await tester.tap(enButton);
    await tester.pumpAndSettle(); // Rebuild state

    // 3. Post-Switch State (English locale)
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Split Tasks Kids'), findsOneWidget);
    expect(find.text('Vitaj späť'), findsNothing);
  });
}
