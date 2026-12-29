import 'package:flutter_test/flutter_test.dart';
import 'package:split_tasks_kids/core/services/app_config.dart';
import 'package:split_tasks_kids/features/auth/data/datasources/auth_service.dart';
import 'package:split_tasks_kids/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:split_tasks_kids/features/auth/presentation/providers/auth_provider.dart';
import 'package:split_tasks_kids/features/testing/data/services/learning_progress_service.dart';

void main() {
  group('LearningProgressService Top-Up & Free Practice Tests', () {
    late AuthProvider authProvider;

    setUp(() {
      AppConfig.useMockData = true;
      authProvider = AuthProvider(AuthRepositoryImpl(AuthService()));
    });

    test('awards 30 on first attempt, only +20 top-up on 50, then 0 and no penalty on replay until reset', () async {
      const fam = 'fam_test';
      const child = 'child_mock_lili';
      const mod = 'pc_safety_hp';

      await LearningProgressService.resetModuleProgress(familyId: fam, moduleId: mod, childId: child);

      // Attempt 1: 30 / 50 -> earns +30
      final r1 = await LearningProgressService.recordAttempt(
        familyId: fam,
        childId: child,
        moduleId: mod,
        moduleType: 'pc',
        attemptPoints: 30,
        maxPoints: 50,
        authProvider: authProvider,
      );
      expect(r1.pointsDelta, 30);
      expect(r1.newEarned, 30);
      expect(r1.remainingPoints, 20);

      // Attempt 2: worse score 20 / 50 -> earns 0, keeps 30
      final r2 = await LearningProgressService.recordAttempt(
        familyId: fam,
        childId: child,
        moduleId: mod,
        moduleType: 'pc',
        attemptPoints: 20,
        maxPoints: 50,
        authProvider: authProvider,
      );
      expect(r2.pointsDelta, 0);
      expect(r2.newEarned, 30);

      // Attempt 3: improves to 50 / 50 -> earns only the missing +20
      final r3 = await LearningProgressService.recordAttempt(
        familyId: fam,
        childId: child,
        moduleId: mod,
        moduleType: 'pc',
        attemptPoints: 50,
        maxPoints: 50,
        authProvider: authProvider,
      );
      expect(r3.pointsDelta, 20);
      expect(r3.newEarned, 50);
      expect(r3.isNowMaxed, isTrue);

      // Attempt 4: already maxed, even if failed/exploded -> 0 penalty (free practice!)
      final r4 = await LearningProgressService.recordAttempt(
        familyId: fam,
        childId: child,
        moduleId: mod,
        moduleType: 'creeper',
        attemptPoints: 0,
        maxPoints: 50,
        failed: true,
        penaltyPoints: 20,
        authProvider: authProvider,
      );
      expect(r4.wasAlreadyMaxed, isTrue);
      expect(r4.pointsDelta, 0);

      // Parent resets module -> child can earn full 50 again
      await LearningProgressService.resetModuleProgress(familyId: fam, moduleId: mod, childId: child);
      final r5 = await LearningProgressService.recordAttempt(
        familyId: fam,
        childId: child,
        moduleId: mod,
        moduleType: 'pc',
        attemptPoints: 50,
        maxPoints: 50,
        authProvider: authProvider,
      );
      expect(r5.pointsDelta, 50);
    });
  });
}
