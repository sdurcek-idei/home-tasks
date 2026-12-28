import 'dart:async';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/family_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_service.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthService _authService;

  AuthRepositoryImpl(this._authService);

  @override
  Stream<UserEntity?> get authStateChanges => _authService.authStateChanges.map((model) => model);

  @override
  Future<UserEntity?> getCurrentUser() async {
    return _authService.currentUser;
  }

  @override
  Future<UserEntity> login(String email, String password) async {
    return await _authService.login(email, password);
  }

  @override
  Future<UserEntity> loginWithCode(String familyCode, String personalCode) async {
    return await _authService.loginWithCode(familyCode, personalCode);
  }

  @override
  Future<UserEntity> registerParent(String email, String password, String displayName, String familyName, {String? familyCode}) async {
    return await _authService.registerParent(email, password, displayName, familyName, familyCode: familyCode);
  }

  @override
  Future<UserEntity> registerChild(String displayName, String parentId, {String? avatarUrl}) async {
    return await _authService.registerChild(displayName, parentId, avatarUrl: avatarUrl);
  }

  @override
  Future<UserEntity> registerCoParent(String displayName, String parentId, {String? avatarUrl}) async {
    return await _authService.registerCoParent(displayName, parentId, avatarUrl: avatarUrl);
  }

  @override
  Future<void> logout() async {
    await _authService.logout();
  }

  @override
  Future<List<UserEntity>> getChildren(String parentId) async {
    final list = await _authService.getChildren(parentId);
    return list.map((e) => e as UserEntity).toList();
  }

  @override
  Future<UserEntity> getChildById(String childId) async {
    return await _authService.getChildById(childId);
  }

  @override
  Future<void> switchMode(bool enableMock) async {
    await _authService.switchMode(enableMock);
  }

  @override
  Future<void> updateAvatar(String userId, String avatarUrl) async {
    await _authService.updateAvatar(userId, avatarUrl);
  }

  @override
  Future<void> unlockAvatarItem(String childId, String itemId, int cost) async {
    await _authService.unlockAvatarItem(childId, itemId, cost);
  }

  @override
  Future<void> adjustChildPoints(String childId, int points) async {
    await _authService.adjustChildPoints(childId, points);
  }

  @override
  Future<void> updateChildProfile(String childId, String displayName, String avatarUrl, {String? pin, int? themeIndex, String? widgetStyle}) async {
    await _authService.updateChildProfile(childId, displayName, avatarUrl, pin: pin, themeIndex: themeIndex, widgetStyle: widgetStyle);
  }

  @override
  Future<void> deleteChild(String childId) async {
    await _authService.deleteChild(childId);
  }

  @override
  Future<List<UserEntity>> getFamilyMembers(String familyId) async {
    final list = await _authService.getFamilyMembers(familyId);
    return list.map((e) => e as UserEntity).toList();
  }

  @override
  Future<String?> getFamilyCode(String familyId) async {
    final fam = await _authService.getFamilyById(familyId);
    return fam?.code;
  }

  @override
  Future<String?> getFamilyName(String familyId) async {
    final fam = await _authService.getFamilyById(familyId);
    return fam?.name;
  }

  @override
  Stream<FamilyEntity?> streamFamily(String familyId) {
    return _authService.streamFamily(familyId).map((model) => model);
  }

  @override
  Future<void> updateFamilyDayMode(String familyId, String dayMode) async {
    await _authService.updateFamilyDayMode(familyId, dayMode);
  }

  @override
  Future<void> updateFamilyChildDayModes(String familyId, Map<String, String> childDayModes) async {
    await _authService.updateFamilyChildDayModes(familyId, childDayModes);
  }

  @override
  Future<void> updateFamilyPassword(String familyId, String familyPassword) async {
    await _authService.updateFamilyPassword(familyId, familyPassword);
  }

  @override
  Future<String> ensureLoginCode(String userId) async {
    return await _authService.ensureLoginCode(userId);
  }
}
