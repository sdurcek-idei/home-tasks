import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.email,
    required super.displayName,
    required super.role,
    super.parentId,
    super.familyId,
    super.points,
    super.avatarUrl,
    super.fcmToken,
    super.loginCode,
    super.passwordHash,
    super.unlockedItems,
    super.streakCount,
    super.lastStreakCompletedDate,
    super.activeStreakTheme,
    super.unlockedStreakThemes,
    super.activeThemeId,
    super.unlockedThemes,
    super.themeIndex,
    super.widgetStyle,
  });

  factory UserModel.fromMap(Map<String, Object?> map, String documentId) {
    return UserModel(
      uid: documentId,
      email: (map['email'] ?? '') as String,
      displayName: (map['displayName'] ?? '') as String,
      role: (map['role'] ?? 'child') as String,
      parentId: map['parentId'] as String?,
      familyId: map['familyId'] as String?,
      points: ((map['points'] ?? 0) as num).toInt(),
      avatarUrl: map['avatarUrl'] as String?,
      fcmToken: map['fcmToken'] as String?,
      loginCode: map['loginCode'] as String?,
      passwordHash: map['passwordHash'] as String?,
      unlockedItems: (map['unlockedItems'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      streakCount: ((map['streakCount'] ?? 0) as num).toInt(),
      lastStreakCompletedDate: (map['lastStreakCompletedDate'] ?? '') as String,
      activeStreakTheme: (map['activeStreakTheme'] ?? 'flame') as String,
      unlockedStreakThemes: (map['unlockedStreakThemes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const ['flame'],
      activeThemeId: (map['activeThemeId'] ?? 'default') as String,
      unlockedThemes: (map['unlockedThemes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const ['default'],
      themeIndex: map['themeIndex'] != null ? ((map['themeIndex']) as num).toInt() : null,
      widgetStyle: map['widgetStyle'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'role': role,
      'parentId': parentId,
      'familyId': familyId,
      'points': points,
      'avatarUrl': avatarUrl,
      'fcmToken': fcmToken,
      'loginCode': loginCode,
      'passwordHash': passwordHash,
      'unlockedItems': unlockedItems,
      'streakCount': streakCount,
      'lastStreakCompletedDate': lastStreakCompletedDate,
      'activeStreakTheme': activeStreakTheme,
      'unlockedStreakThemes': unlockedStreakThemes,
      'activeThemeId': activeThemeId,
      'unlockedThemes': unlockedThemes,
      'themeIndex': themeIndex,
      'widgetStyle': widgetStyle,
    };
  }

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      uid: entity.uid,
      email: entity.email,
      displayName: entity.displayName,
      role: entity.role,
      parentId: entity.parentId,
      familyId: entity.familyId,
      points: entity.points,
      avatarUrl: entity.avatarUrl,
      fcmToken: entity.fcmToken,
      loginCode: entity.loginCode,
      passwordHash: entity.passwordHash,
      unlockedItems: entity.unlockedItems,
      streakCount: entity.streakCount,
      lastStreakCompletedDate: entity.lastStreakCompletedDate,
      activeStreakTheme: entity.activeStreakTheme,
      unlockedStreakThemes: entity.unlockedStreakThemes,
      activeThemeId: entity.activeThemeId,
      unlockedThemes: entity.unlockedThemes,
      themeIndex: entity.themeIndex,
      widgetStyle: entity.widgetStyle,
    );
  }
}
