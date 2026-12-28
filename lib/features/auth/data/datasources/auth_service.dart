import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/errors/failures.dart';
import '../models/user_model.dart';
import '../models/family_model.dart';

class AuthService {
  fb_auth.FirebaseAuth get _firebaseAuth => fb_auth.FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Stream for current user profile changes
  final StreamController<UserModel?> _userStreamController = StreamController<UserModel?>.broadcast();
  UserModel? _currentUser;
  StreamSubscription<fb_auth.User?>? _fbAuthSubscription;
  StreamSubscription<DocumentSnapshot>? _userDocSubscription;

  // Mock Database in-memory
  static final Map<String, UserModel> _mockUsers = {
    'stefan_mock_id': const UserModel(
      uid: 'stefan_mock_id',
      email: 'stefan@example.com',
      displayName: 'Štefan',
      role: 'parent',
      parentId: null,
      familyId: 'family_mock_id',
      points: 0,
      avatarUrl: 'assets/images/3d_slider/stefan_3d.png',
      fcmToken: 'mock_fcm_token_stefan',
      loginCode: '0000',
      passwordHash: '0000',
      themeIndex: 5,
    ),
    'mirka_mock_id': const UserModel(
      uid: 'mirka_mock_id',
      email: 'mirka@example.com',
      displayName: 'Mirka',
      role: 'parent',
      parentId: null,
      familyId: 'family_mock_id',
      points: 0,
      avatarUrl: 'assets/images/3d_slider/mirka_3d.png',
      fcmToken: 'mock_fcm_token_mirka',
      loginCode: '0000',
      passwordHash: '0000',
      themeIndex: 0,
    ),
    'child_mock_lili': const UserModel(
      uid: 'child_mock_lili',
      email: 'lili@example.com',
      displayName: 'Lili',
      role: 'child',
      parentId: 'stefan_mock_id',
      familyId: 'family_mock_id',
      points: 150,
      avatarUrl: 'assets/images/3d_slider/lili_3d.png',
      fcmToken: 'mock_fcm_token_lili',
      loginCode: '1111',
      passwordHash: '1111',
      themeIndex: 1,
    ),
    'child_mock_julka': const UserModel(
      uid: 'child_mock_julka',
      email: 'julka@example.com',
      displayName: 'Julka',
      role: 'child',
      parentId: 'stefan_mock_id',
      familyId: 'family_mock_id',
      points: 95,
      avatarUrl: 'assets/images/3d_slider/julka_3d.png',
      fcmToken: 'mock_fcm_token_julka',
      loginCode: '1111',
      passwordHash: '1111',
      themeIndex: 3,
    ),
    'child_mock_olivia': const UserModel(
      uid: 'child_mock_olivia',
      email: 'olivia@example.com',
      displayName: 'Olivia',
      role: 'child',
      parentId: 'stefan_mock_id',
      familyId: 'family_mock_id',
      points: 210,
      avatarUrl: 'assets/images/3d_slider/olivia_3d.png',
      fcmToken: 'mock_fcm_token_olivia',
      loginCode: '1111',
      passwordHash: '1111',
      themeIndex: 4,
    ),
  };

  static final Map<String, FamilyModel> _mockFamilies = {
    'family_mock_id': FamilyModel(
      id: 'family_mock_id',
      name: 'Ďurčekovci',
      code: 'DURC9X',
      createdBy: 'stefan_mock_id',
      createdAt: DateTime.now(),
    ),
  };

  static final StreamController<Map<String, FamilyModel>> _familiesStreamController = StreamController<Map<String, FamilyModel>>.broadcast();

  void _initFirebaseListener() {
    if (_fbAuthSubscription != null) return;
    try {
      _fbAuthSubscription = _firebaseAuth.authStateChanges().listen((fb_auth.User? fbUser) {
        _userDocSubscription?.cancel();
        _userDocSubscription = null;

        if (AppConfig.useMockData) return;
        if (fbUser == null) {
          _currentUser = null;
          _userStreamController.add(null);
        } else {
          _userDocSubscription = _firestore.collection('users').doc(fbUser.uid).snapshots().listen((doc) {
            if (AppConfig.useMockData) return;
            if (doc.exists && doc.data() != null) {
              final parsedUser = UserModel.fromMap(doc.data()!, doc.id);
              
              if (parsedUser.role == 'child' && parsedUser.streakCount > 0) {
                final today = DateTime.now();
                final todayStr = "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";
                final yesterday = today.subtract(const Duration(days: 1));
                final yesterdayStr = "${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}";
                
                final lastDate = parsedUser.lastStreakCompletedDate;
                if (lastDate != todayStr && lastDate != yesterdayStr && lastDate.isNotEmpty) {
                  _firestore.collection('users').doc(parsedUser.uid).update({
                    'streakCount': 0,
                  });
                  return;
                }
              }
              
              _currentUser = parsedUser;
              _userStreamController.add(_currentUser);
            } else {
              _currentUser = null;
              _userStreamController.add(null);
            }
          }, onError: (e) {
            _currentUser = null;
            _userStreamController.add(null);
          });
        }
      });
    } catch (e) {
      debugPrint("Failed to setup Firebase listener: $e");
    }
  }

  AuthService() {
    if (AppConfig.useMockData) {
      // Start with no user logged in or parent auto-login for testing
      _currentUser = null;
      _userStreamController.add(_currentUser);
    } else {
      _initFirebaseListener();
    }
  }

  Future<void> switchMode(bool enableMock) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('use_mock_data', enableMock);
    } catch (e) {
      debugPrint("Failed to save mode preference: $e");
    }

    if (!enableMock) {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      AppConfig.useMockData = false;
      _initFirebaseListener();
    } else {
      AppConfig.useMockData = true;
    }

    await logout();
  }

  Stream<UserModel?> get authStateChanges => _userStreamController.stream;

  UserModel? get currentUser => _currentUser;

  Future<UserModel> login(String email, String password) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 500)); // Simulate delay
      // Find matching mock user by email
      final match = _mockUsers.values.firstWhere(
        (u) => u.email.toLowerCase() == email.toLowerCase(),
        orElse: () => _mockUsers['stefan_mock_id']!,
      );

      _currentUser = match;
      _userStreamController.add(_currentUser);
      return match;
    }

    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        throw const AuthFailure("Failed to sign in: User is null");
      }

      final doc = await _firestore.collection('users').doc(credential.user!.uid).get();
      if (!doc.exists || doc.data() == null) {
        throw const AuthFailure("User record does not exist in database");
      }

      final userModel = UserModel.fromMap(doc.data()!, doc.id);
      _currentUser = userModel;
      _userStreamController.add(_currentUser);
      return userModel;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFailure(e.message ?? "Authentication failed");
    } catch (e) {
      throw AuthFailure(e.toString());
    }
  }

  Future<UserModel> registerParent(String email, String password, String displayName, String familyName, {String? familyCode}) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 500));
      final exists = _mockUsers.values.any((u) => u.email.toLowerCase() == email.toLowerCase());
      if (exists) {
        throw const AuthFailure("User already exists with this email (Mock Mode)");
      }

      String familyId;
      if (familyCode != null && familyCode.trim().isNotEmpty) {
        final matchFamily = _mockFamilies.values.firstWhere(
          (f) => f.code.toUpperCase() == familyCode.trim().toUpperCase(),
          orElse: () => throw const AuthFailure("Family code not found (Mock Mode)"),
        );
        familyId = matchFamily.id;
      } else {
        familyId = 'family_mock_id_${DateTime.now().millisecondsSinceEpoch}';
        final newFam = FamilyModel(
          id: familyId,
          name: familyName,
          code: _generateRandomFamilyCode(),
          createdBy: 'parent_mock_id_placeholder',
          createdAt: DateTime.now(),
        );
        _mockFamilies[familyId] = newFam;
      }

      final uid = 'parent_mock_id_${DateTime.now().millisecondsSinceEpoch}';
      final newUser = UserModel(
        uid: uid,
        email: email,
        displayName: displayName,
        role: 'parent',
        parentId: null,
        familyId: familyId,
        points: 0,
        avatarUrl: 'https://api.dicebear.com/7.x/adventurer/png?seed=$displayName',
      );

      if (familyCode == null || familyCode.trim().isEmpty) {
        final newFam = _mockFamilies[familyId]!;
        _mockFamilies[familyId] = FamilyModel(
          id: newFam.id,
          name: newFam.name,
          code: newFam.code,
          createdBy: uid,
          createdAt: newFam.createdAt,
        );
      }

      _mockUsers[uid] = newUser;
      _currentUser = newUser;
      _userStreamController.add(_currentUser);
      return newUser;
    }

    try {
      String? familyId;
      if (familyCode != null && familyCode.trim().isNotEmpty) {
        final query = await _firestore
            .collection('families')
            .where('code', isEqualTo: familyCode.trim().toUpperCase())
            .limit(1)
            .get();

        if (query.docs.isEmpty) {
          throw const AuthFailure("Family code not found.");
        }
        familyId = query.docs.first.id;
      }

      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        throw const AuthFailure("User creation returned empty payload");
      }

      final uid = credential.user!.uid;

      if (familyId == null) {
        final familyRef = _firestore.collection('families').doc();
        familyId = familyRef.id;

        String newCode = '';
        bool codeUnique = false;
        final random = Random();
        int attempts = 0;
        while (!codeUnique && attempts < 10) {
          newCode = List.generate(6, (_) => random.nextInt(36).toRadixString(36).toUpperCase()).join();
          final codeQuery = await _firestore
              .collection('families')
              .where('code', isEqualTo: newCode)
              .limit(1)
              .get();
          codeUnique = codeQuery.docs.isEmpty;
          attempts++;
        }
        if (newCode.isEmpty || !codeUnique) {
          newCode = 'FAM${random.nextInt(9000) + 1000}';
        }

        final newFam = FamilyModel(
          id: familyId,
          name: familyName,
          code: newCode,
          createdBy: uid,
          createdAt: DateTime.now(),
        );

        await familyRef.set(newFam.toMap());
      }

      final newUser = UserModel(
        uid: uid,
        email: email,
        displayName: displayName,
        role: 'parent',
        parentId: null,
        familyId: familyId,
        points: 0,
        avatarUrl: 'https://api.dicebear.com/7.x/adventurer/png?seed=$displayName',
      );

      await _firestore.collection('users').doc(uid).set(newUser.toMap());
      _currentUser = newUser;
      _userStreamController.add(_currentUser);
      return newUser;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFailure(e.message ?? "Failed to register parent");
    } catch (e) {
      throw AuthFailure(e.toString());
    }
  }

  Future<UserModel> _registerFamilyMember(String displayName, String parentId, String role, {String? avatarUrl}) async {
    final random = Random();
    String code = '';
    bool codeUnique = false;
    
    int attempts = 0;
    while (!codeUnique && attempts < 10) {
      code = List.generate(6, (_) => random.nextInt(10).toString()).join();
      attempts++;
      if (AppConfig.useMockData) {
        codeUnique = !_mockUsers.values.any((u) => u.loginCode == code);
      } else {
        try {
          final query = await _firestore
              .collection('users')
              .where('loginCode', isEqualTo: code)
              .get();
          codeUnique = query.docs.isEmpty;
        } catch (e) {
          codeUnique = true;
        }
      }
    }

    final String generatedEmail = '${role}.${code}@family-duties.com';
    final String generatedPassword = '${role}_${code}_pass';

    String? familyId;
    if (AppConfig.useMockData) {
      familyId = _mockUsers[parentId]?.familyId;
    } else {
      final parentDoc = await _firestore.collection('users').doc(parentId).get();
      familyId = parentDoc.data()?['familyId'] as String?;
    }

    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 500));
      final uid = '${role}_mock_id_${DateTime.now().millisecondsSinceEpoch}';
      final newMember = UserModel(
        uid: uid,
        email: generatedEmail,
        displayName: displayName,
        role: role,
        parentId: parentId,
        familyId: familyId,
        points: 0,
        avatarUrl: avatarUrl ?? 'https://api.dicebear.com/7.x/adventurer/png?seed=$displayName',
        loginCode: code,
        passwordHash: generatedPassword,
      );

      _mockUsers[uid] = newMember;
      return newMember;
    }

    final String appName = 'SecondaryApp';
    try {
      FirebaseApp tempApp;
      if (Firebase.apps.any((app) => app.name == appName)) {
        tempApp = Firebase.app(appName);
      } else {
        tempApp = await Firebase.initializeApp(
          name: appName,
          options: Firebase.app().options,
        );
      }
      fb_auth.FirebaseAuth tempAuth = fb_auth.FirebaseAuth.instanceFor(app: tempApp);
      
      final credential = await tempAuth.createUserWithEmailAndPassword(
        email: generatedEmail,
        password: generatedPassword,
      );
      
      final uid = credential.user!.uid;
      final newMember = UserModel(
        uid: uid,
        email: generatedEmail,
        displayName: displayName,
        role: role,
        parentId: parentId,
        familyId: familyId,
        points: 0,
        avatarUrl: avatarUrl ?? 'https://api.dicebear.com/7.x/adventurer/png?seed=$displayName',
        loginCode: code,
        passwordHash: generatedPassword,
      );

      final tempFirestore = FirebaseFirestore.instanceFor(app: tempApp);
      await tempFirestore.collection('users').doc(uid).set(newMember.toMap());
      
      try {
        await tempAuth.signOut();
      } catch (_) {}
      
      return newMember;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFailure(e.message ?? "Failed to register family member");
    } catch (e) {
      throw AuthFailure(e.toString());
    }
  }

  Future<UserModel> registerChild(String displayName, String parentId, {String? avatarUrl}) async {
    return _registerFamilyMember(displayName, parentId, 'child', avatarUrl: avatarUrl);
  }

  Future<UserModel> registerCoParent(String displayName, String parentId, {String? avatarUrl}) async {
    return _registerFamilyMember(displayName, parentId, 'parent', avatarUrl: avatarUrl);
  }

  Future<UserModel> loginWithCode(String familyCode, String personalCode) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 500));
      
      // 1. Find family in Mock DB
      final familyMatch = _mockFamilies.values.firstWhere(
        (f) => f.code.toUpperCase() == familyCode.trim().toUpperCase(),
        orElse: () => throw const AuthFailure("Kód rodiny neexistuje."),
      );
      
      // 2. Find user in Mock DB matching familyId and personalCode
      final match = _mockUsers.values.firstWhere(
        (u) => u.familyId == familyMatch.id && u.loginCode == personalCode,
        orElse: () => throw const AuthFailure("Neplatný osobný kód."),
      );

      _currentUser = match;
      _userStreamController.add(_currentUser);
      return match;
    }

    try {
      // 1. Find family by familyCode in Firestore
      final familyQuery = await _firestore
          .collection('families')
          .where('code', isEqualTo: familyCode.trim().toUpperCase())
          .limit(1)
          .get();
      
      if (familyQuery.docs.isEmpty) {
        throw const AuthFailure("Kód rodiny neexistuje.");
      }
      
      final familyId = familyQuery.docs.first.id;

      // 2. Find user by familyId and loginCode in Firestore
      final userQuery = await _firestore
          .collection('users')
          .where('familyId', isEqualTo: familyId)
          .where('loginCode', isEqualTo: personalCode.trim())
          .limit(1)
          .get();
          
      if (userQuery.docs.isEmpty) {
        throw const AuthFailure("Neplatný osobný kód.");
      }
      
      final userDoc = userQuery.docs.first;
      final email = userDoc.data()['email'] as String? ?? '';
      final password = userDoc.data()['passwordHash'] as String? ?? '';
      
      if (email.isEmpty || password.isEmpty) {
        throw const AuthFailure("Prihlasovacie údaje tohto účtu nie sú kompletné.");
      }

      // 3. Authenticate with email/password
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        throw const AuthFailure("Prihlásenie zlyhalo. Užívateľ neexistuje.");
      }

      final doc = await _firestore.collection('users').doc(credential.user!.uid).get();
      if (!doc.exists || doc.data() == null) {
        throw const AuthFailure("Profil užívateľov neexistuje v databáze.");
      }

      final userModel = UserModel.fromMap(doc.data()!, doc.id);
      _currentUser = userModel;
      _userStreamController.add(_currentUser);
      return userModel;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const AuthFailure("Neplatný osobný kód alebo kód rodiny.");
      }
      throw AuthFailure(e.message ?? "Authentication failed");
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure(e.toString());
    }
  }

  Future<void> logout() async {
    _userDocSubscription?.cancel();
    _userDocSubscription = null;
    if (AppConfig.useMockData) {
      _currentUser = null;
      _userStreamController.add(null);
      return;
    }
    await _firebaseAuth.signOut();
  }

  Future<List<UserModel>> getChildren(String parentId) async {
    if (AppConfig.useMockData) {
      final familyId = _mockUsers[parentId]?.familyId ?? 'family_mock_id';
      await Future.delayed(const Duration(milliseconds: 100));
      return _mockUsers.values
          .where((u) => u.familyId == familyId && u.role == 'child')
          .toList();
    }

    try {
      final parentDoc = await _firestore.collection('users').doc(parentId).get();
      final familyId = parentDoc.data()?['familyId'] as String?;

      if (familyId != null) {
        final querySnapshot = await _firestore
            .collection('users')
            .where('familyId', isEqualTo: familyId)
            .where('role', isEqualTo: 'child')
            .get();

        final list = querySnapshot.docs
            .map((doc) => UserModel.fromMap(doc.data(), doc.id))
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (e) {
      debugPrint("Failed to fetch children from Firestore: $e");
    }

    final fallbackFamilyId = _mockUsers[parentId]?.familyId ?? 'family_mock_id';
    return _mockUsers.values
        .where((u) => u.familyId == fallbackFamilyId && u.role == 'child')
        .toList();
  }

  Future<List<UserModel>> getFamilyMembers(String familyId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 100));
      return _mockUsers.values
          .where((u) => u.familyId == 'family_mock_id' || u.familyId == familyId)
          .toList();
    }

    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('familyId', isEqualTo: familyId)
          .get();

      final list = querySnapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
      if (list.isNotEmpty) return list;
    } catch (e) {
      debugPrint("Failed to fetch family members from Firestore: $e");
    }

    return _mockUsers.values.toList();
  }

  Future<FamilyModel?> getFamilyById(String familyId) async {
    if (AppConfig.useMockData) {
      return _mockFamilies[familyId];
    }

    try {
      final doc = await _firestore.collection('families').doc(familyId).get();
      if (!doc.exists) return null;
      return FamilyModel.fromMap(doc.data()!, doc.id);
    } catch (e) {
      return null;
    }
  }

  static String _generateRandomFamilyCode() {
    final random = Random();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  Future<UserModel> getChildById(String childId) async {
    if (AppConfig.useMockData) {
      final child = _mockUsers[childId];
      if (child != null) {
        return child;
      }
    }

    try {
      final doc = await _firestore.collection('users').doc(childId).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, doc.id);
      }
      if (_mockUsers.containsKey(childId)) {
        return _mockUsers[childId]!;
      }
      throw const DatabaseFailure("Child user not found");
    } catch (e) {
      if (_mockUsers.containsKey(childId)) {
        return _mockUsers[childId]!;
      }
      throw DatabaseFailure("Failed to fetch child: $e");
    }
  }

  Future<void> updateAvatar(String userId, String avatarUrl) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final user = _mockUsers[userId];
      if (user != null) {
        _mockUsers[userId] = UserModel.fromEntity(user.copyWith(avatarUrl: avatarUrl));
        if (_currentUser?.uid == userId) {
          _currentUser = _mockUsers[userId];
          _userStreamController.add(_currentUser);
        }
      }
      return;
    }

    try {
      await _firestore.collection('users').doc(userId).update({
        'avatarUrl': avatarUrl,
      });
      if (_currentUser?.uid == userId) {
        _currentUser = UserModel.fromEntity(_currentUser!.copyWith(avatarUrl: avatarUrl));
        _userStreamController.add(_currentUser);
      }
    } catch (e) {
      throw DatabaseFailure("Failed to update avatar: $e");
    }
  }

  Future<void> unlockAvatarItem(String childId, String itemId, int cost) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final child = _mockUsers[childId];
      if (child == null) {
        throw const DatabaseFailure("Child not found");
      }
      if (child.points < cost) {
        throw const DatabaseFailure("Nedostatok bodov na odomknutie.");
      }
      final updatedList = List<String>.from(child.unlockedItems)..add(itemId);
      _mockUsers[childId] = UserModel.fromEntity(child.copyWith(
        points: child.points - cost,
        unlockedItems: updatedList,
      ));
      
      if (_currentUser?.uid == childId) {
        _currentUser = _mockUsers[childId];
        _userStreamController.add(_currentUser);
      }
      return;
    }

    try {
      final userRef = _firestore.collection('users').doc(childId);
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(userRef);
        if (!snapshot.exists) {
          throw const DatabaseFailure("User profile not found");
        }
        
        final data = snapshot.data();
        final currentPoints = (data?['points'] as num?)?.toInt() ?? 0;
        if (currentPoints < cost) {
          throw const DatabaseFailure("Nedostatok bodov na odomknutie.");
        }
        
        final unlocked = List<String>.from((data?['unlockedItems'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const []);
        if (!unlocked.contains(itemId)) {
          unlocked.add(itemId);
        }
        
        transaction.update(userRef, {
          'points': currentPoints - cost,
          'unlockedItems': unlocked,
        });
      });

      // Update local _currentUser if it is the current logged in child
      if (_currentUser?.uid == childId) {
        final updatedList = List<String>.from(_currentUser!.unlockedItems)..add(itemId);
        _currentUser = UserModel.fromEntity(_currentUser!.copyWith(
          points: _currentUser!.points - cost,
          unlockedItems: updatedList,
        ));
        _userStreamController.add(_currentUser);
      }
    } catch (e) {
      if (e is DatabaseFailure) rethrow;
      throw DatabaseFailure("Failed to unlock avatar item: $e");
    }
  }


  Future<void> adjustChildPoints(String childId, int points) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final child = _mockUsers[childId];
      if (child != null) {
        _mockUsers[childId] = UserModel.fromEntity(child.copyWith(points: child.points + points));
      }
      return;
    }

    try {
      await _firestore.collection('users').doc(childId).update({
        'points': FieldValue.increment(points),
      });
    } catch (e) {
      throw DatabaseFailure("Failed to adjust points: $e");
    }
  }

  Future<void> updateChildProfile(String childId, String displayName, String avatarUrl, {String? pin, int? themeIndex, String? widgetStyle}) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      final child = _mockUsers[childId];
      if (child != null) {
        _mockUsers[childId] = UserModel.fromEntity(child.copyWith(
          displayName: displayName,
          avatarUrl: avatarUrl,
          passwordHash: pin != null && pin.isNotEmpty ? pin : child.passwordHash,
          loginCode: pin != null && pin.isNotEmpty ? pin : child.loginCode,
          themeIndex: themeIndex ?? child.themeIndex,
          widgetStyle: widgetStyle ?? child.widgetStyle,
        ));
      }
      return;
    }

    try {
      final Map<String, dynamic> updates = {
        'displayName': displayName,
        'avatarUrl': avatarUrl,
      };
      if (pin != null && pin.isNotEmpty) {
        updates['passwordHash'] = pin;
        updates['loginCode'] = pin;
      }
      if (themeIndex != null) {
        updates['themeIndex'] = themeIndex;
      }
      if (widgetStyle != null) {
        updates['widgetStyle'] = widgetStyle;
      }
      await _firestore.collection('users').doc(childId).update(updates);
    } catch (e) {
      throw DatabaseFailure("Failed to update child profile: $e");
    }
  }

  Future<void> deleteChild(String childId) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      _mockUsers.remove(childId);
      return;
    }

    try {
      await _firestore.collection('users').doc(childId).delete();
    } catch (e) {
      throw DatabaseFailure("Failed to delete child profile: $e");
    }
  }

  Stream<FamilyModel?> streamFamily(String familyId) async* {
    if (AppConfig.useMockData) {
      yield _mockFamilies[familyId];
      yield* _familiesStreamController.stream.map((fams) => fams[familyId]);
      return;
    }

    yield* _firestore
        .collection('families')
        .doc(familyId)
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists || snapshot.data() == null) return null;
          return FamilyModel.fromMap(snapshot.data()!, snapshot.id);
        });
  }

  Future<void> updateFamilyDayMode(String familyId, String dayMode) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      final fam = _mockFamilies[familyId];
      if (fam != null) {
        final updatedChildModes = Map<String, String>.from(fam.childDayModes);
        for (final k in _mockUsers.values.where((u) => u.familyId == familyId && u.isChild)) {
          updatedChildModes[k.uid] = dayMode;
        }
        _mockFamilies[familyId] = FamilyModel(
          id: fam.id,
          name: fam.name,
          code: fam.code,
          createdBy: fam.createdBy,
          createdAt: fam.createdAt,
          dayMode: dayMode,
          familyPassword: fam.familyPassword,
          childDayModes: updatedChildModes,
        );
        _familiesStreamController.add(Map.from(_mockFamilies));
      }
      return;
    }

    try {
      await _firestore.collection('families').doc(familyId).update({
        'dayMode': dayMode,
      });
    } catch (e) {
      throw DatabaseFailure("Failed to update family day mode: $e");
    }
  }

  Future<void> updateFamilyChildDayModes(String familyId, Map<String, String> childDayModes) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 100));
      final fam = _mockFamilies[familyId];
      if (fam != null) {
        _mockFamilies[familyId] = FamilyModel(
          id: fam.id,
          name: fam.name,
          code: fam.code,
          createdBy: fam.createdBy,
          createdAt: fam.createdAt,
          dayMode: fam.dayMode,
          familyPassword: fam.familyPassword,
          childDayModes: Map.from(childDayModes),
        );
        _familiesStreamController.add(Map.from(_mockFamilies));
      }
      return;
    }

    try {
      await _firestore.collection('families').doc(familyId).update({
        'childDayModes': childDayModes,
      });
    } catch (e) {
      debugPrint("Failed to update child day modes: $e");
    }
  }

  Future<void> updateFamilyPassword(String familyId, String familyPassword) async {
    if (AppConfig.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      final fam = _mockFamilies[familyId];
      if (fam != null) {
        _mockFamilies[familyId] = FamilyModel(
          id: fam.id,
          name: fam.name,
          code: fam.code,
          createdBy: fam.createdBy,
          createdAt: fam.createdAt,
          dayMode: fam.dayMode,
          familyPassword: familyPassword,
        );
        _familiesStreamController.add(Map.from(_mockFamilies));
      }
      return;
    }

    try {
      await _firestore.collection('families').doc(familyId).update({
        'familyPassword': familyPassword,
      });
    } catch (e) {
      throw DatabaseFailure("Failed to update family password: $e");
    }
  }

  // Helper method to update points in memory for Mock Mode
  static void mockUpdateChildPoints(String childId, int additionalPoints) {
    final child = _mockUsers[childId];
    if (child != null) {
      _mockUsers[childId] = UserModel.fromEntity(child.copyWith(points: child.points + additionalPoints));
    }
  }

  static void mockUpdateChildStreak(String childId) {
    final child = _mockUsers[childId];
    if (child != null) {
      final lastStreakDate = child.lastStreakCompletedDate;
      final currentStreak = child.streakCount;
      
      final today = DateTime.now();
      final todayStr = "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";
      
      final yesterday = today.subtract(const Duration(days: 1));
      final yesterdayStr = "${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}";
      
      int newStreak = currentStreak;
      String newStreakDate = lastStreakDate;
      
      if (lastStreakDate != todayStr) {
        if (lastStreakDate == yesterdayStr) {
          newStreak = currentStreak + 1;
        } else {
          newStreak = 1;
        }
        newStreakDate = todayStr;
        
        _mockUsers[childId] = UserModel.fromEntity(child.copyWith(
          streakCount: newStreak,
          lastStreakCompletedDate: newStreakDate,
        ));
      }
    }
  }

  static void mockUnlockStreakTheme(String childId, String themeId, int cost) {
    final child = _mockUsers[childId];
    if (child != null) {
      final List<String> unlocked = List.from(child.unlockedStreakThemes);
      if (!unlocked.contains(themeId)) {
        unlocked.add(themeId);
      }
      _mockUsers[childId] = UserModel.fromEntity(child.copyWith(
        points: child.points - cost,
        activeStreakTheme: themeId,
        unlockedStreakThemes: unlocked,
      ));
    }
  }

  static void mockSetActiveStreakTheme(String childId, String themeId) {
    final child = _mockUsers[childId];
    if (child != null) {
      _mockUsers[childId] = UserModel.fromEntity(child.copyWith(
        activeStreakTheme: themeId,
      ));
    }
  }

  Future<String> ensureLoginCode(String uid) async {
    if (AppConfig.useMockData) {
      final user = _mockUsers[uid];
      if (user != null && user.loginCode != null && user.loginCode!.isNotEmpty) {
        return user.loginCode!;
      }
      final random = Random();
      String code = List.generate(6, (_) => random.nextInt(10).toString()).join();
      if (user != null) {
        final updated = UserModel.fromEntity(user.copyWith(loginCode: code));
        _mockUsers[uid] = updated;
        if (_currentUser?.uid == uid) {
          _currentUser = updated;
          _userStreamController.add(updated);
        }
      }
      return code;
    }

    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      final existingCode = userDoc.data()?['loginCode'] as String?;
      if (existingCode != null && existingCode.isNotEmpty) {
        return existingCode;
      }

      final random = Random();
      String code = '';
      bool unique = false;
      int attempts = 0;
      while (!unique && attempts < 10) {
        code = List.generate(6, (_) => random.nextInt(10).toString()).join();
        attempts++;
        final query = await _firestore
            .collection('users')
            .where('loginCode', isEqualTo: code)
            .get();
        unique = query.docs.isEmpty;
      }

      await _firestore.collection('users').doc(uid).update({'loginCode': code});
      if (_currentUser?.uid == uid) {
        _currentUser = UserModel.fromEntity(_currentUser!.copyWith(loginCode: code));
        _userStreamController.add(_currentUser);
      }
      return code;
    } catch (_) {
      return '123456';
    }
  }
}
