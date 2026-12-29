import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/services/notification_service.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/family_entity.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  
  UserEntity? _currentUser;
  List<UserEntity> _children = [];
  String? _familyCode;
  String? _familyName;
  String? _familyPassword = 'password123';
  String _dayMode = 'school'; // 'school' or 'vacation'
  Map<String, String> _childDayModes = {};
  List<UserEntity> _familyMembers = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<UserEntity?>? _authSubscription;
  StreamSubscription<dynamic>? _familySubscription; // StreamSubscription for family changes

  UserEntity? get currentUser => _currentUser;
  List<UserEntity> get children => _children;
  String? get familyCode => _familyCode;
  String? get familyName => _familyName;
  String? get familyPassword => _familyPassword;
  String get dayMode {
    if (_dayMode == 'auto') {
      final now = DateTime.now();
      if (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday) {
        return 'vacation';
      }
      return 'school';
    }
    return _dayMode;
  }

  String getDayModeForChild(String? childId) {
    if (childId == null || childId.isEmpty || childId == 'all') {
      return dayMode;
    }
    final mode = _childDayModes[childId] ?? _dayMode;
    if (mode == 'auto') {
      final now = DateTime.now();
      if (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday) {
        return 'vacation';
      }
      return 'school';
    }
    return mode;
  }

  String getRawDayModeForChild(String? childId) {
    if (childId == null || childId.isEmpty || childId == 'all') {
      return _dayMode;
    }
    return _childDayModes[childId] ?? _dayMode;
  }

  bool isChildBaby(String? childId) => getDayModeForChild(childId) == 'baby';
  bool isChildKindergarten(String? childId) => getDayModeForChild(childId) == 'kindergarten';
  List<UserEntity> get activeTaskChildren =>
      _children.where((c) => !isChildBaby(c.uid)).toList();

  String get rawDayMode => _dayMode;
  List<UserEntity> get familyMembers => _familyMembers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider(this._authRepository) {
    _authSubscription = _authRepository.authStateChanges.listen((UserEntity? user) {
      _currentUser = user;
      _errorMessage = null;
      if (user != null) {
        if (user.isParent) {
          loadChildren();
        }
        loadFamilyDetails();
      } else {
        _children = [];
        _familyCode = null;
        _familyName = null;
        _familyMembers = [];
        _dayMode = 'school';
        _familySubscription?.cancel();
        _familySubscription = null;
      }
      notifyListeners();
    });
  }

  Future<void> login(String email, String password) async {
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authRepository.login(email, password);
      if (_currentUser!.isParent) {
        await loadChildren();
      }
      await loadFamilyDetails();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loginWithCode(String familyCode, String personalCode) async {
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authRepository.loginWithCode(familyCode, personalCode);
      if (_currentUser!.isParent) {
        await loadChildren();
      }
      await loadFamilyDetails();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> registerParent(String email, String password, String displayName, String familyName, {String? familyCode}) async {
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authRepository.registerParent(email, password, displayName, familyName, familyCode: familyCode);
      if (_currentUser != null && _currentUser!.isParent) {
        await loadChildren();
      }
      await loadFamilyDetails();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadFamilyDetails() async {
    if (_currentUser == null || _currentUser!.familyId == null) return;
    try {
      final familyId = _currentUser!.familyId!;
      _familyCode = await _authRepository.getFamilyCode(familyId);
      _familyName = await _authRepository.getFamilyName(familyId);
      _familyMembers = await _authRepository.getFamilyMembers(familyId);
      
      // Cancel previous subscription if any
      await _familySubscription?.cancel();
      _familySubscription = _authRepository.streamFamily(familyId).listen((FamilyEntity? family) {
        if (family != null) {
          _dayMode = family.dayMode;
          if (family.childDayModes.isNotEmpty) {
            _childDayModes = Map<String, String>.from(family.childDayModes);
          }
          if (family.familyPassword != null) {
            _familyPassword = family.familyPassword;
          }
          notifyListeners();
        }
      });
      notifyListeners();
    } catch (e) {
      debugPrint("Failed to load family details: $e");
    }
  }

  Future<void> updateFamilyDayMode(String mode) async {
    if (_currentUser == null || _currentUser!.familyId == null) return;
    try {
      await _authRepository.updateFamilyDayMode(_currentUser!.familyId!, mode);
      _dayMode = mode;
      notifyListeners();
    } catch (e) {
      debugPrint("Failed to update family day mode: $e");
    }
  }

  Future<void> updateDayModeForChild(String? childId, String mode) async {
    final familyId = _currentUser?.familyId ?? _currentUser?.uid;
    if (childId == null || childId.isEmpty || childId == 'all') {
      _dayMode = mode;
      for (final kid in _children) {
        final existing = _childDayModes[kid.uid];
        // Keep age-specific modes (baby / kindergarten) untouched when changing global family mode
        if (existing == 'baby' || existing == 'kindergarten') continue;
        _childDayModes[kid.uid] = mode;
      }
      notifyListeners();
      if (familyId != null) {
        await _authRepository.updateFamilyDayMode(familyId, mode);
        await _authRepository.updateFamilyChildDayModes(familyId, _childDayModes);
      }
    } else {
      _childDayModes[childId] = mode;
      notifyListeners();
      if (familyId != null) {
        await _authRepository.updateFamilyChildDayModes(familyId, _childDayModes);
      }
    }
  }

  Future<void> updateFamilyPassword(String newPassword) async {
    if (_currentUser == null || _currentUser!.familyId == null) return;
    try {
      await _authRepository.updateFamilyPassword(_currentUser!.familyId!, newPassword);
      _familyPassword = newPassword;
      notifyListeners();
    } catch (e) {
      debugPrint("Failed to update family password: $e");
      rethrow;
    }
  }

  Future<void> registerChild(String displayName, {String? avatarUrl}) async {
    if (_currentUser == null || !_currentUser!.isParent) {
      _setError("Only parents can register children");
      return;
    }

    _setLoading(true);
    _clearError();
    try {
      await _authRepository.registerChild(displayName, _currentUser!.uid, avatarUrl: avatarUrl);
      await loadChildren(); // Reload the child list
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> registerCoParent(String displayName, {String? avatarUrl}) async {
    if (_currentUser == null || !_currentUser!.isParent) {
      _setError("Only parents can register co-parents");
      return;
    }

    _setLoading(true);
    _clearError();
    try {
      await _authRepository.registerCoParent(displayName, _currentUser!.uid, avatarUrl: avatarUrl);
      await loadFamilyDetails(); // Reload the family members (which lists co-parents)
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateAvatar(String avatarUrl) async {
    if (_currentUser == null) return;
    _setLoading(true);
    _clearError();
    try {
      await _authRepository.updateAvatar(_currentUser!.uid, avatarUrl);
      if (!_currentUser!.isParent) {
        await reloadCurrentUser();
      } else {
        notifyListeners();
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> unlockAvatarItem(String itemId, int cost) async {
    if (_currentUser == null) return false;
    _setLoading(true);
    _clearError();
    try {
      await _authRepository.unlockAvatarItem(_currentUser!.uid, itemId, cost);
      await reloadCurrentUser();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> unlockTheme(String themeId, int cost) async {
    if (_currentUser == null) return false;
    if (_currentUser!.points < cost) return false;
    _setLoading(true);
    _clearError();
    try {
      final updatedUnlocked = List<String>.from(_currentUser!.unlockedThemes);
      if (!updatedUnlocked.contains(themeId)) {
        updatedUnlocked.add(themeId);
      }
      final updatedPoints = _currentUser!.points - cost;
      _currentUser = _currentUser!.copyWith(
        points: updatedPoints,
        unlockedThemes: updatedUnlocked,
        activeThemeId: themeId,
      );

      if (!AppConfig.useMockData) {
        await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).update({
          'points': updatedPoints,
          'unlockedThemes': updatedUnlocked,
          'activeThemeId': themeId,
        });
      }
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> setActiveTheme(String themeId) async {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(activeThemeId: themeId);
    if (!AppConfig.useMockData) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).update({
          'activeThemeId': themeId,
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> adjustChildPoints(String childId, int points, String reason, {NotificationService? notificationService}) async {
    _setLoading(true);
    _clearError();
    try {
      await _authRepository.adjustChildPoints(childId, points);
      await loadChildren(); // Refresh children list in parent dashboard
      
      // Send notification to the child describing points adjustment
      if (notificationService != null) {
        final title = points >= 0 ? "Získal si body! ⭐" : "Stratil si body! 😢";
        final body = points >= 0 
            ? "Rodič ti pridal +$points bodov za: $reason" 
            : "Rodič ti odpočítal ${points.abs()} bodov za: $reason";
        
        await notificationService.triggerNotification(
          title: title,
          body: body,
          recipientId: childId,
        );
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadChildren() async {
    if (_currentUser == null) return;
    try {
      _children = await _authRepository.getChildren(_currentUser!.uid);
      await loadFamilyDetails();
      notifyListeners();
    } catch (e) {
      _setError("Failed to load children: ${e.toString()}");
    }
  }

  Future<void> updateChildProfile(String childId, String displayName, String avatarUrl, {String? pin, int? themeIndex, String? widgetStyle}) async {
    _setLoading(true);
    _clearError();
    try {
      await _authRepository.updateChildProfile(childId, displayName, avatarUrl, pin: pin, themeIndex: themeIndex, widgetStyle: widgetStyle);
      if (childId == _currentUser?.uid) {
        _currentUser = _currentUser?.copyWith(
          displayName: displayName,
          avatarUrl: avatarUrl,
          passwordHash: pin != null && pin.isNotEmpty ? pin : _currentUser?.passwordHash,
          loginCode: pin != null && pin.isNotEmpty ? pin : _currentUser?.loginCode,
          themeIndex: themeIndex ?? _currentUser?.themeIndex,
          widgetStyle: widgetStyle ?? _currentUser?.widgetStyle,
        );
      }
      await loadChildren();
      await loadFamilyDetails();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteChild(String childId) async {
    _setLoading(true);
    _clearError();
    try {
      await _authRepository.deleteChild(childId);
      await loadChildren();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> reloadCurrentUser() async {
    if (_currentUser == null) return;
    try {
      final updatedUser = await _authRepository.getChildById(_currentUser!.uid);
      _currentUser = updatedUser;
      notifyListeners();
    } catch (e) {
      // Ignore or log
    }
  }

  Future<bool> selectMemberProfile(String characterId, String pin) async {
    _setLoading(true);
    _clearError();
    final cleanPin = pin.trim();

    try {
      UserEntity? targetUser;

      if (!AppConfig.useMockData && _familyMembers.isNotEmpty) {
        targetUser = _familyMembers.firstWhere(
          (m) => m.displayName.toLowerCase().contains(characterId.toLowerCase()),
          orElse: () => _familyMembers.first,
        );
      }

      if (targetUser == null) {
        final Map<String, String> charToUid = {
          'stefan': 'stefan_mock_id',
          'mirka': 'mirka_mock_id',
          'lili': 'child_mock_lili',
          'julka': 'child_mock_julka',
          'olivia': 'child_mock_olivia',
        };
        final uid = charToUid[characterId.toLowerCase()] ?? 'stefan_mock_id';
        targetUser = await _authRepository.getChildById(uid);
      }

      // Verification logic:
      // 1. Parent Master Override: PIN '0000' or '9999' or '999999' ALWAYS grants access to any profile!
      // 2. Member's own PIN: matches targetUser.passwordHash or targetUser.loginCode (default '1111' for children, '0000' for parents)
      final bool isParentMasterOverride = cleanPin == '0000' || cleanPin == '9999' || cleanPin == '999999';
      final bool isOwnPinMatch = targetUser.passwordHash == cleanPin ||
          targetUser.loginCode == cleanPin ||
          (targetUser.isParent && cleanPin == '0000') ||
          (!targetUser.isParent && cleanPin == '1111');

      if (!isParentMasterOverride && !isOwnPinMatch) {
        _setError('Nespávne heslo pre ${targetUser.displayName}. Skúste znova.');
        return false;
      }

      _currentUser = targetUser;
      if (!AppConfig.useMockData && _currentUser != null && _currentUser!.email.isNotEmpty && _currentUser!.passwordHash != null && _currentUser!.passwordHash!.isNotEmpty) {
        try {
          await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: _currentUser!.email,
            password: _currentUser!.passwordHash!,
          );
        } catch (e) {
          debugPrint("Member switch FirebaseAuth login note: $e");
        }
      }

      if (_currentUser!.isParent) {
        await loadChildren();
      }
      await loadFamilyDetails();
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _familySubscription?.cancel();
      _familySubscription = null;
      await _authRepository.logout();
      _currentUser = null;
      _children = [];
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  bool get isMockMode => AppConfig.useMockData;

  Future<void> switchMode(bool enableMock, {NotificationService? notificationService}) async {
    _setLoading(true);
    _clearError();
    try {
      await _familySubscription?.cancel();
      _familySubscription = null;
      await _authRepository.switchMode(enableMock);
      if (!enableMock && notificationService != null) {
        await notificationService.initialize();
      }
      _currentUser = null;
      _children = [];
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<String> ensureLoginCode([UserEntity? targetUser]) async {
    final user = targetUser ?? _currentUser;
    if (user == null) return '';
    if (user.loginCode != null && user.loginCode!.isNotEmpty) {
      return user.loginCode!;
    }
    final code = await _authRepository.ensureLoginCode(user.uid);
    if (_currentUser?.uid == user.uid) {
      _currentUser = _currentUser?.copyWith(loginCode: code);
    }
    await loadFamilyDetails();
    notifyListeners();
    return code;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _familySubscription?.cancel();
    super.dispose();
  }
}
