import 'package:flutter_test/flutter_test.dart';
import 'package:split_tasks_kids/features/auth/data/models/user_model.dart';
import 'package:split_tasks_kids/features/auth/domain/entities/user_entity.dart';

void main() {
  group('UserModel Mapping Tests', () {
    test('should map from Firestore Map correctly for Parent', () {
      // Arrange
      final Map<String, Object?> map = {
        'email': 'parent@test.com',
        'displayName': 'Mom & Dad',
        'role': 'parent',
        'parentId': null,
        'familyId': 'family_123',
        'points': 0,
        'avatarUrl': 'https://avatar.url',
        'fcmToken': 'token_abc',
        'loginCode': '123456',
        'passwordHash': 'secretpwd',
        'unlockedItems': ['acc_glasses', 'acc_crown'],
      };

      // Act
      final model = UserModel.fromMap(map, 'parent_id_123');

      // Assert
      expect(model.uid, 'parent_id_123');
      expect(model.email, 'parent@test.com');
      expect(model.displayName, 'Mom & Dad');
      expect(model.role, 'parent');
      expect(model.parentId, isNull);
      expect(model.familyId, 'family_123');
      expect(model.points, 0);
      expect(model.avatarUrl, 'https://avatar.url');
      expect(model.fcmToken, 'token_abc');
      expect(model.loginCode, '123456');
      expect(model.passwordHash, 'secretpwd');
      expect(model.isParent, isTrue);
      expect(model.isChild, isFalse);
      expect(model.unlockedItems, ['acc_glasses', 'acc_crown']);
      expect(model.streakCount, 0);
      expect(model.lastStreakCompletedDate, '');
      expect(model.activeStreakTheme, 'flame');
      expect(model.unlockedStreakThemes, ['flame']);
    });

    test('should map from Firestore Map correctly for Child with default fallbacks', () {
      // Arrange
      final Map<String, Object?> map = {
        'email': 'alex@test.com',
        'displayName': 'Alex',
        // 'role' is missing, should default to 'child'
        'parentId': 'parent_id_123',
        'familyId': 'family_123',
        'points': 55.5, // num type should be cast to int
        'avatarUrl': null,
        'loginCode': null,
        'streakCount': 3,
        'lastStreakCompletedDate': '2026-08-01',
        'activeStreakTheme': 'lightning',
        'unlockedStreakThemes': ['flame', 'lightning'],
      };

      // Act
      final model = UserModel.fromMap(map, 'child_id_123');

      // Assert
      expect(model.uid, 'child_id_123');
      expect(model.email, 'alex@test.com');
      expect(model.displayName, 'Alex');
      expect(model.role, 'child');
      expect(model.parentId, 'parent_id_123');
      expect(model.familyId, 'family_123');
      expect(model.points, 55);
      expect(model.avatarUrl, isNull);
      expect(model.loginCode, isNull);
      expect(model.isParent, isFalse);
      expect(model.isChild, isTrue);
      expect(model.unlockedItems, const []);
      expect(model.streakCount, 3);
      expect(model.lastStreakCompletedDate, '2026-08-01');
      expect(model.activeStreakTheme, 'lightning');
      expect(model.unlockedStreakThemes, ['flame', 'lightning']);
    });

    test('should map toMap correctly', () {
      // Arrange
      const model = UserModel(
        uid: 'user_id_123',
        email: 'user@test.com',
        displayName: 'User Name',
        role: 'child',
        parentId: 'parent_123',
        familyId: 'family_123',
        points: 40,
        avatarUrl: 'https://avatar.url/123',
        fcmToken: 'token_123',
        loginCode: '654321',
        passwordHash: 'childpwd',
        unlockedItems: ['acc_glasses'],
        streakCount: 5,
        lastStreakCompletedDate: '2026-08-02',
        activeStreakTheme: 'minecraft',
        unlockedStreakThemes: ['flame', 'minecraft'],
      );

      // Act
      final result = model.toMap();

      // Assert
      expect(result['email'], 'user@test.com');
      expect(result['displayName'], 'User Name');
      expect(result['role'], 'child');
      expect(result['parentId'], 'parent_123');
      expect(result['familyId'], 'family_123');
      expect(result['points'], 40);
      expect(result['avatarUrl'], 'https://avatar.url/123');
      expect(result['fcmToken'], 'token_123');
      expect(result['loginCode'], '654321');
      expect(result['passwordHash'], 'childpwd');
      expect(result['unlockedItems'], ['acc_glasses']);
      expect(result['streakCount'], 5);
      expect(result['lastStreakCompletedDate'], '2026-08-02');
      expect(result['activeStreakTheme'], 'minecraft');
      expect(result['unlockedStreakThemes'], ['flame', 'minecraft']);
    });

    test('should map fromEntity correctly', () {
      // Arrange
      const entity = UserEntity(
        uid: 'entity_id',
        email: 'entity@test.com',
        displayName: 'Entity Name',
        role: 'parent',
        loginCode: '111111',
        passwordHash: 'parentpwd',
        unlockedItems: ['acc_wizard'],
        streakCount: 2,
        lastStreakCompletedDate: '2026-07-31',
        activeStreakTheme: 'dragon',
        unlockedStreakThemes: ['flame', 'dragon'],
      );

      // Act
      final model = UserModel.fromEntity(entity);

      // Assert
      expect(model.uid, 'entity_id');
      expect(model.email, 'entity@test.com');
      expect(model.displayName, 'Entity Name');
      expect(model.role, 'parent');
      expect(model.points, 0);
      expect(model.loginCode, '111111');
      expect(model.passwordHash, 'parentpwd');
      expect(model.unlockedItems, ['acc_wizard']);
      expect(model.streakCount, 2);
      expect(model.lastStreakCompletedDate, '2026-07-31');
      expect(model.activeStreakTheme, 'dragon');
      expect(model.unlockedStreakThemes, ['flame', 'dragon']);
    });
  });
}
