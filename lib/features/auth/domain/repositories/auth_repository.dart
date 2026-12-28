import '../entities/user_entity.dart';
import '../entities/family_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> login(String email, String password);
  Future<UserEntity> loginWithCode(String familyCode, String personalCode);
  Future<UserEntity> registerParent(String email, String password, String displayName, String familyName, {String? familyCode});
  Future<UserEntity> registerChild(String displayName, String parentId, {String? avatarUrl});
  Future<UserEntity> registerCoParent(String displayName, String parentId, {String? avatarUrl});
  Future<void> logout();
  Future<UserEntity?> getCurrentUser();
  Future<List<UserEntity>> getChildren(String parentId);
  Future<UserEntity> getChildById(String childId);
  Stream<UserEntity?> get authStateChanges;
  Future<void> switchMode(bool enableMock);
  Future<void> updateAvatar(String userId, String avatarUrl);
  Future<void> unlockAvatarItem(String childId, String itemId, int cost);
  Future<void> adjustChildPoints(String childId, int points);
  Future<void> updateChildProfile(String childId, String displayName, String avatarUrl, {String? pin, int? themeIndex, String? widgetStyle});
  Future<void> deleteChild(String childId);
  Future<List<UserEntity>> getFamilyMembers(String familyId);
  Future<String?> getFamilyCode(String familyId);
  Future<String?> getFamilyName(String familyId);
  Stream<FamilyEntity?> streamFamily(String familyId);
  Future<void> updateFamilyDayMode(String familyId, String dayMode);
  Future<void> updateFamilyChildDayModes(String familyId, Map<String, String> childDayModes);
  Future<void> updateFamilyPassword(String familyId, String familyPassword);
  Future<String> ensureLoginCode(String userId);
}
