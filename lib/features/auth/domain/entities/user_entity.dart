class UserEntity {
  final String uid;
  final String email;
  final String displayName;
  final String role; // 'parent' or 'child'
  final String? parentId; // links child to parent
  final String? familyId; // links user to their family group
  final int points; // score for kids
  final String? avatarUrl;
  final String? fcmToken;
  final String? loginCode; // unique login code for children
  final String? passwordHash; // generated password for auth login
  final List<String> unlockedItems;
  final int streakCount;
  final String lastStreakCompletedDate;
  final String activeStreakTheme;
  final List<String> unlockedStreakThemes;
  final String activeThemeId;
  final List<String> unlockedThemes;
  final int? themeIndex;
  final String? widgetStyle;

  const UserEntity({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.parentId,
    this.familyId,
    this.points = 0,
    this.avatarUrl,
    this.fcmToken,
    this.loginCode,
    this.passwordHash,
    this.unlockedItems = const [],
    this.streakCount = 0,
    this.lastStreakCompletedDate = '',
    this.activeStreakTheme = 'flame',
    this.unlockedStreakThemes = const ['flame'],
    this.activeThemeId = 'default',
    this.unlockedThemes = const ['default'],
    this.themeIndex,
    this.widgetStyle,
  });

  bool get isParent => role == 'parent';
  bool get isChild => role == 'child';

  UserEntity copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? role,
    String? parentId,
    String? familyId,
    int? points,
    String? avatarUrl,
    String? fcmToken,
    String? loginCode,
    String? passwordHash,
    List<String>? unlockedItems,
    int? streakCount,
    String? lastStreakCompletedDate,
    String? activeStreakTheme,
    List<String>? unlockedStreakThemes,
    String? activeThemeId,
    List<String>? unlockedThemes,
    int? themeIndex,
    String? widgetStyle,
  }) {
    return UserEntity(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      parentId: parentId ?? this.parentId,
      familyId: familyId ?? this.familyId,
      points: points ?? this.points,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      fcmToken: fcmToken ?? this.fcmToken,
      loginCode: loginCode ?? this.loginCode,
      passwordHash: passwordHash ?? this.passwordHash,
      unlockedItems: unlockedItems ?? this.unlockedItems,
      streakCount: streakCount ?? this.streakCount,
      lastStreakCompletedDate: lastStreakCompletedDate ?? this.lastStreakCompletedDate,
      activeStreakTheme: activeStreakTheme ?? this.activeStreakTheme,
      unlockedStreakThemes: unlockedStreakThemes ?? this.unlockedStreakThemes,
      activeThemeId: activeThemeId ?? this.activeThemeId,
      unlockedThemes: unlockedThemes ?? this.unlockedThemes,
      themeIndex: themeIndex ?? this.themeIndex,
      widgetStyle: widgetStyle ?? this.widgetStyle,
    );
  }
}
