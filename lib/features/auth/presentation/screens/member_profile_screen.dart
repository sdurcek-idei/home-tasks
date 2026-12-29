import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/services/app_config.dart';
import '../../../../core/utils/avatar_helper.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';
import '../widgets/avatar_selector.dart';
import '../widgets/avatar_widget.dart';

class MemberProfileScreen extends StatefulWidget {
  final UserEntity member;

  const MemberProfileScreen({super.key, required this.member});

  @override
  State<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends State<MemberProfileScreen> {
  late TextEditingController _fullNameController;
  late TextEditingController _nicknameController;
  late TextEditingController _pinController;
  late TextEditingController _familyPasswordController;
  late TextEditingController _birthdateController;
  late TextEditingController _requestPromptController;

  // New member form controllers
  final _newFullNameController = TextEditingController();
  final _newNicknameController = TextEditingController();
  final _newPinController = TextEditingController();
  final _newBirthdateController = TextEditingController(text: '2016-05-12');
  String _newRole = 'Dieťa';
  String _newAvatarKey = 'lili';

  late String _selectedAvatarUrl;
  bool _isPasswordVisible = false;
  bool _isFamilyPasswordVisible = false;
  bool _isSaving = false;
  bool _isRequestPanelOpen = false;
  bool _isQrCodePanelOpen = false;
  bool _isCreateMemberPanelOpen = false;
  bool _hasGeneratedVariants = false;
  int _selectedVariantIndex = 0;
  String _widgetStyle = 'priesvitne';

  int _selectedThemeIndex = 0;

  final List<Map<String, dynamic>> _themePalettes = [
    {
      'name': 'Emerald',
      'gradient': [const Color(0xFF059669), const Color(0xFF047857)],
      'swatchColor': const Color(0xFF10B981),
    },
    {
      'name': 'Purple',
      'gradient': [const Color(0xFF7E22CE), const Color(0xFF6B21A8)],
      'swatchColor': const Color(0xFFA855F7),
    },
    {
      'name': 'Amber',
      'gradient': [const Color(0xFFD97706), const Color(0xFFB45309)],
      'swatchColor': const Color(0xFBF59E0B),
    },
    {
      'name': 'Cyan',
      'gradient': [const Color(0xFF0284C7), const Color(0xFF0369A1)],
      'swatchColor': const Color(0xFF06B6D4),
    },
    {
      'name': 'Violet',
      'gradient': [const Color(0xFFC026D3), const Color(0xFFA21CAF)],
      'swatchColor': const Color(0xFFEC4899),
    },
    {
      'name': 'Blue',
      'gradient': [const Color(0xFF2563EB), const Color(0xFF1D4ED8)],
      'swatchColor': const Color(0xFF3B82F6),
    },
  ];

  final Map<String, Map<String, dynamic>> _characterConfigs = {
    'stefan': {
      'name': 'Štefan',
      'role': 'Rodič (Otec)',
      'image': 'assets/images/3d_slider/stefan_3d.png',
      'themeIndex': 5,
      'watermark': 'ŠTEFAN',
    },
    'mirka': {
      'name': 'Mirka',
      'role': 'Rodič (Mama)',
      'image': 'assets/images/3d_slider/mirka_3d.png',
      'themeIndex': 0,
      'watermark': 'MIRKA',
    },
    'lili': {
      'name': 'Lili',
      'role': 'Člen Rodiny (Dieťa)',
      'image': 'assets/images/3d_slider/lili_3d.png',
      'themeIndex': 1,
      'watermark': 'LILI',
    },
    'julka': {
      'name': 'Julka',
      'role': 'Člen Rodiny (Dieťa)',
      'image': 'assets/images/3d_slider/julka_3d.png',
      'themeIndex': 3,
      'watermark': 'JULKA',
    },
    'olivia': {
      'name': 'Olivia',
      'role': 'Člen Rodiny (Dieťa)',
      'image': 'assets/images/3d_slider/olivia_3d.png',
      'themeIndex': 4,
      'watermark': 'OLIVIA',
    },
  };

  final List<Map<String, String>> _generatedVariants = [
    {
      'title': 'Variant 1: Cyberpunk 3D',
      'image': 'assets/images/3d_slider/lili_3d.png',
    },
    {
      'title': 'Variant 2: Rozprávková',
      'image': 'assets/images/3d_slider/julka_3d.png',
    },
    {
      'title': 'Variant 3: Eko Hrdina',
      'image': 'assets/images/3d_slider/olivia_3d.png',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.member.displayName);
    _nicknameController = TextEditingController(text: widget.member.displayName);
    _pinController = TextEditingController(
      text: widget.member.passwordHash ?? widget.member.loginCode ?? (widget.member.isParent ? '0000' : '1111'),
    );
    final authProv = Provider.of<AuthProvider>(context, listen: false);
    _familyPasswordController = TextEditingController(text: authProv.familyPassword ?? 'password123');
    _birthdateController = TextEditingController(text: '2014-06-15');
    _requestPromptController = TextEditingController();
    _selectedAvatarUrl = widget.member.avatarUrl ??
        (widget.member.isParent ? 'assets/images/3d_slider/stefan_3d.png' : 'assets/images/3d_slider/lili_3d.png');
    _widgetStyle = widget.member.widgetStyle ?? 'priesvitne';

    // Infer theme index or load saved themeIndex
    if (widget.member.themeIndex != null) {
      _selectedThemeIndex = widget.member.themeIndex!;
    } else {
      final lowerName = widget.member.displayName.toLowerCase();
      for (final entry in _characterConfigs.entries) {
        final key = entry.key;
        if (lowerName.contains(key) ||
            (key == 'stefan' && (lowerName.contains('stef') || lowerName.contains('štef'))) ||
            (key == 'mirka' && (lowerName.contains('mirk') || lowerName.contains('mira'))) ||
            (key == 'julka' && (lowerName.contains('julk') || lowerName.contains('juli')))) {
          _selectedThemeIndex = entry.value['themeIndex'] as int;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicknameController.dispose();
    _pinController.dispose();
    _familyPasswordController.dispose();
    _birthdateController.dispose();
    _requestPromptController.dispose();

    _newFullNameController.dispose();
    _newNicknameController.dispose();
    _newPinController.dispose();
    _newBirthdateController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _getCharacterConfig() {
    final lowerName = widget.member.displayName.toLowerCase();
    for (final entry in _characterConfigs.entries) {
      final key = entry.key;
      if (lowerName.contains(key) ||
          (key == 'stefan' && (lowerName.contains('stef') || lowerName.contains('štef'))) ||
          (key == 'mirka' && (lowerName.contains('mirk') || lowerName.contains('mira'))) ||
          (key == 'julka' && (lowerName.contains('julk') || lowerName.contains('juli')))) {
        return entry.value;
      }
    }
    return {
      'name': widget.member.displayName,
      'role': widget.member.isParent ? 'Rodič' : 'Člen Rodiny',
      'image': _selectedAvatarUrl.startsWith('assets/')
          ? _selectedAvatarUrl
          : (widget.member.isParent ? 'assets/images/3d_slider/stefan_3d.png' : 'assets/images/3d_slider/lili_3d.png'),
      'watermark': widget.member.displayName.toUpperCase(),
    };
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      await authProvider.updateChildProfile(
        widget.member.uid,
        _fullNameController.text.trim(),
        _selectedAvatarUrl,
        pin: _pinController.text.trim(),
        themeIndex: _selectedThemeIndex,
        widgetStyle: _widgetStyle,
      );

      try {
        final prefs = await SharedPreferences.getInstance();
        final bgType = _widgetStyle == 'biele'
            ? 'white'
            : (_widgetStyle == 'tmave' ? 'dark' : 'transparent');
        await prefs.setString('widget_background_type', bgType);
        await prefs.setInt('widget_theme_index', _selectedThemeIndex);
        await HomeWidget.saveWidgetData<String>('widget_background_type', bgType);
        await HomeWidget.saveWidgetData<int>('widget_theme_index', _selectedThemeIndex);
        await HomeWidget.updateWidget(name: 'TodoWidgetProvider', androidName: 'TodoWidgetProvider');
        await HomeWidget.updateWidget(name: 'ParentWidgetProvider', androidName: 'ParentWidgetProvider');
      } catch (_) {}

      final isParentUser = authProvider.currentUser?.isParent ?? true;
      if (isParentUser && _familyPasswordController.text.trim().isNotEmpty) {
        await authProvider.updateFamilyPassword(_familyPasswordController.text.trim());
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✨ Zmeny profilu boli úspešne uložené!"),
            backgroundColor: Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );

        final isEditingOtherMember = widget.member.uid != authProvider.currentUser?.uid;
        if (isEditingOtherMember) {
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) Navigator.of(context).pop();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Chyba pri ukladaní: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleCreateMember() async {
    if (_newFullNameController.text.trim().isEmpty) return;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final avatarPath = 'assets/images/3d_slider/${_newAvatarKey}_3d.png';
    final name = _newFullNameController.text.trim();

    try {
      if (_newRole.contains('Rodič')) {
        await authProvider.registerCoParent(name, avatarUrl: avatarPath);
      } else {
        await authProvider.registerChild(name, avatarUrl: avatarPath);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("🎉 Člen '$name' bol úspešne vytvorený!"),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        _newFullNameController.clear();
        _newNicknameController.clear();
        _newPinController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Chyba: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final charConfig = _getCharacterConfig();
    final activeGradient = _themePalettes[_selectedThemeIndex]['gradient'] as List<Color>;
    final authProvider = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final isDark = themeProvider.isDarkMode;
    final isParentUser = authProvider.currentUser?.isParent ?? true;
    final isParentMember = widget.member.isParent;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Navigation Header (Matching profile.html)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withOpacity(0.4) : Colors.black.withOpacity(0.04),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Text("👤", style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              langProvider.languageCode == 'sk' ? "NASTAVENIE PROFILU" : "PROFILE SETTINGS",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDark ? Colors.white : const Color(0xFF1E293B),
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.home_rounded, size: 16, color: isDark ? Colors.white : const Color(0xFF1E293B)),
                      label: Text(langProvider.languageCode == 'sk' ? "Domov" : "Home", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200,
                        foregroundColor: isDark ? Colors.white : const Color(0xFF1E293B),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: isDark ? Colors.white.withOpacity(0.25) : Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Main Responsive Layout Grid: Left (3D Stage & Parent QR) & Right (Form Card)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 850;
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 440,
                          child: Column(
                            children: [
                              _build3DStageCard(charConfig, activeGradient),
                              if (isParentMember) ...[
                                const SizedBox(height: 20),
                                _buildParentQrCard(authProvider, langProvider, isDark: isDark),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(child: _buildProfileFormCard(charConfig, authProvider, isParentUser, langProvider, isDark: isDark)),
                      ],
                    );
                  } else {
                    return Column(
                      children: [
                        _build3DStageCard(charConfig, activeGradient),
                        if (isParentMember) ...[
                          const SizedBox(height: 20),
                          _buildParentQrCard(authProvider, langProvider, isDark: isDark),
                        ],
                        const SizedBox(height: 24),
                        _buildProfileFormCard(charConfig, authProvider, isParentUser, langProvider, isDark: isDark),
                      ],
                    );
                  }
                },
              ),

              const SizedBox(height: 30),

              // Parent Admin Section (Matching profile.html) - ONLY visible on parent's OWN profile
              if (isParentUser && widget.member.uid == authProvider.currentUser?.uid) _buildParentAdminSection(authProvider, isDark: isDark),
            ],
          ),
        ),
      ),
    );
  }

  // 1. 3D Stage Card Component (Matching profile.html)
  Widget _build3DStageCard(Map<String, dynamic> charConfig, List<Color> activeGradient) {
    return Container(
      height: 600,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: activeGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: activeGradient.first.withOpacity(0.4),
            blurRadius: 35,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Role Badge top-left
          Positioned(
            top: 24,
            left: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25)),
              ),
              child: Text(
                (charConfig['role'] as String).toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),

          // Points Badge top-right
          Positioned(
            top: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.shade700.withOpacity(0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.shade300),
                boxShadow: [
                  BoxShadow(color: Colors.amber.shade700.withOpacity(0.4), blurRadius: 10),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    "${widget.member.points} Pts",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Watermark Text behind character
          Positioned(
            top: 90,
            child: Text(
              charConfig['watermark'] as String,
              style: TextStyle(
                fontSize: 68,
                fontWeight: FontWeight.w900,
                color: Colors.white.withOpacity(0.85),
                letterSpacing: 4,
                shadows: [
                  Shadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
                ],
              ),
            ),
          ),

          // Stage Floor Shadow
          Positioned(
            bottom: 20,
            child: Container(
              width: 320,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(160),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.6),
                    blurRadius: 25,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),

          // 3D Character Render Image
          Positioned(
            bottom: 0,
            child: SizedBox(
              height: 480,
              child: Image.asset(
                charConfig['image'] as String,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => CircleAvatar(
                  radius: 100,
                  backgroundColor: Colors.white24,
                  child: AvatarWidget(avatarUrl: _selectedAvatarUrl, radius: 90),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Parent Login QR Code Card Component (Click to expand/collapse below 3D stage)
  Widget _buildParentQrCard(AuthProvider authProvider, LanguageProvider langProvider, {required bool isDark}) {
    final familyCode = authProvider.familyCode;
    final familyPassword = authProvider.familyPassword ?? 'password123';
    final parentUser = widget.member;
    final qrData = "${familyCode ?? ''}:${familyPassword}:${parentUser.loginCode ?? ''}";
    final isSk = langProvider.languageCode == 'sk';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isQrCodePanelOpen = !_isQrCodePanelOpen;
              });
            },
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  const Text("📱", style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isSk ? "Prihlasovací QR Kód Rodiny" : "Family Login QR Code",
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Icon(
                    _isQrCodePanelOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                    size: 26,
                  ),
                ],
              ),
            ),
          ),
          if (_isQrCodePanelOpen) ...[
            Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade200),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    isSk
                        ? "Naskenuj tento kód v aplikácii na inom zariadení pre okamžité prihlásenie rodiny"
                        : "Scan this code in the app on another device for instant family login",
                    style: TextStyle(
                      color: isDark ? Colors.white.withOpacity(0.6) : Colors.grey.shade600,
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 15,
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: 180,
                      height: 180,
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 180.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Builder(
                    builder: (context) {
                      final profileColor = AppColors.getThemeColorByIndex(
                        parentUser.themeIndex,
                        displayName: parentUser.displayName,
                        avatarUrl: parentUser.avatarUrl,
                      );
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: profileColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: profileColor.withOpacity(0.25)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              "${isSk ? 'Kód rodiny' : 'Family Code'}: ${familyCode ?? '—'}",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: profileColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${isSk ? 'Heslo rodiny' : 'Family Password'}: $familyPassword",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: profileColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${isSk ? 'Osobný kód' : 'Personal PIN'}: ${parentUser.loginCode ?? '—'}",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: profileColor.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 2. Profile Form Settings Card Component (Matching profile.html)
  Widget _buildProfileFormCard(Map<String, dynamic> charConfig, AuthProvider authProvider, bool isParentUser, LanguageProvider langProvider, {required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.04) : Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.4) : Colors.black.withOpacity(0.05),
            blurRadius: 30,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Osobné Údaje Profilu",
            style: TextStyle(
              color: isDark ? Colors.white : const Color(0xFF1E293B),
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Upravte si údaje profilu, heslo, tému a vyžiadajte nového 3D avatara",
            style: TextStyle(color: isDark ? Colors.white.withOpacity(0.6) : Colors.grey.shade600, fontSize: 13),
          ),
          Divider(color: isDark ? Colors.white12 : Colors.grey.shade300, height: 36),

          // Inputs Grid
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Meno a Priezvisko
              _buildInputLabel("👤 Meno a Priezvisko", isDark: isDark),
              const SizedBox(height: 8),
              _buildDarkTextField(_fullNameController, "Zadajte meno...", isDark: isDark),

              const SizedBox(height: 18),

              // Prezývka
              _buildInputLabel("⭐ Prezývka (Voliteľné)", isDark: isDark),
              const SizedBox(height: 8),
              _buildDarkTextField(_nicknameController, "Zadajte prezývku...", isDark: isDark),

              const SizedBox(height: 18),

              // Heslo Profilu with 👁️ button
              _buildInputLabel("🔑 Heslo do profilu", isDark: isDark),
              const SizedBox(height: 8),
              TextFormField(
                controller: _pinController,
                obscureText: !_isPasswordVisible,
                keyboardType: TextInputType.number,
                style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 15),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
                  hintText: "Nové heslo...",
                  hintStyle: TextStyle(color: isDark ? Colors.white.withOpacity(0.3) : Colors.grey.shade400),
                  suffixIcon: IconButton(
                    icon: Text(_isPasswordVisible ? "🙈" : "👁️", style: const TextStyle(fontSize: 18)),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              if (isParentUser) ...[
                _buildInputLabel("🏠 Heslo pre Vstup do Rodiny", isDark: isDark),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _familyPasswordController,
                  obscureText: !_isFamilyPasswordVisible,
                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 15),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
                    hintText: "Spoločné heslo rodiny...",
                    hintStyle: TextStyle(color: isDark ? Colors.white.withOpacity(0.3) : Colors.grey.shade400),
                    suffixIcon: IconButton(
                      icon: Text(_isFamilyPasswordVisible ? "🙈" : "👁️", style: const TextStyle(fontSize: 18)),
                      onPressed: () {
                        setState(() {
                          _isFamilyPasswordVisible = !_isFamilyPasswordVisible;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Dátum Narodenia
              _buildInputLabel("🎂 Dátum Narodenia", isDark: isDark),
              const SizedBox(height: 8),
              _buildDarkTextField(_birthdateController, "YYYY-MM-DD", isDark: isDark),
            ],
          ),

          const SizedBox(height: 28),

          // Aktuálny Avatar Profilu Box (Matching profile.html)
          _buildInputLabel("🎭 Aktuálny Avatar Profilu", isDark: isDark),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 64,
                        height: 64,
                        color: isDark ? Colors.white.withOpacity(0.12) : Colors.white,
                        padding: const EdgeInsets.all(4),
                        child: AvatarWidget(avatarUrl: _selectedAvatarUrl, radius: 28),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.member.displayName.toUpperCase(),
                            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Aktívny 3D Profilový Avatar",
                            style: TextStyle(color: isDark ? Colors.white.withOpacity(0.6) : Colors.grey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _isRequestPanelOpen = !_isRequestPanelOpen;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("✨", style: TextStyle(fontSize: 16)),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                "Vyžiadať nového 3D avatara s popisom",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Avatar Request Prompt Panel (Matching profile.html)
          if (_isRequestPanelOpen) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A).withOpacity(0.85) : Colors.purple.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFA855F7).withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInputLabel("📝 Popíš akého nového avatara chceš:", isDark: isDark),
                  const SizedBox(height: 8),
                  _buildDarkTextField(
                    _requestPromptController,
                    "Napr. Minecraft hrdina, Pokémon tréner, Cyberpunk princ...",
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildIdeaTag("🎮 Minecraft Hrdina", isDark: isDark),
                      _buildIdeaTag("⚡ Pokémon Tréner", isDark: isDark),
                      _buildIdeaTag("✨ Rozprávková Princezná", isDark: isDark),
                      _buildIdeaTag("🚀 Vesmírny Astronaut", isDark: isDark),
                      _buildIdeaTag("🥷 Nindža Hrdina", isDark: isDark),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _hasGeneratedVariants = true;
                        });
                      },
                      icon: const Text("📩"),
                      label: const Text(
                        "Odoslať žiadosť rodičovi na schválenie",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 3 Generated Variants Panel (Matching profile.html)
          if (_hasGeneratedVariants) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A).withOpacity(0.9) : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "🎉 Rodič schválil žiadosť! Vyber si z 3 nových variantov:",
                    style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: List.generate(_generatedVariants.length, (idx) {
                      final item = _generatedVariants[idx];
                      final isSelected = _selectedVariantIndex == idx;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedVariantIndex = idx),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF10B981).withOpacity(0.25) : (isDark ? Colors.white.withOpacity(0.07) : Colors.white),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF10B981) : (isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 80,
                                  child: Image.asset(item['image']!, fit: BoxFit.contain),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['title']!,
                                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 10, fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedAvatarUrl = _generatedVariants[_selectedVariantIndex]['image']!;
                          _hasGeneratedVariants = false;
                          _isRequestPanelOpen = false;
                        });
                      },
                      icon: const Text("🎉"),
                      label: const Text(
                        "Aktivovať vybraného avatara",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 28),

          // Language Selector Section (For every user profile)
          _buildInputLabel(
            langProvider.languageCode == 'sk' ? "🌐 Jazyk Aplikácie" : "🌐 App Language",
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => langProvider.setLanguage('sk'),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: langProvider.languageCode == 'sk'
                            ? (_themePalettes[_selectedThemeIndex]['swatchColor'] as Color)
                            : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: langProvider.languageCode == 'sk'
                              ? (_themePalettes[_selectedThemeIndex]['swatchColor'] as Color)
                              : (isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade300),
                        ),
                        boxShadow: langProvider.languageCode == 'sk'
                            ? [BoxShadow(color: (_themePalettes[_selectedThemeIndex]['swatchColor'] as Color).withOpacity(0.35), blurRadius: 8)]
                            : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("🇸🇰", style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 6),
                            Text(
                              "Slovenčina",
                              style: TextStyle(
                                color: langProvider.languageCode == 'sk'
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : const Color(0xFF1E293B)),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => langProvider.setLanguage('en'),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: langProvider.languageCode == 'en'
                            ? (_themePalettes[_selectedThemeIndex]['swatchColor'] as Color)
                            : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: langProvider.languageCode == 'en'
                              ? (_themePalettes[_selectedThemeIndex]['swatchColor'] as Color)
                              : (isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade300),
                        ),
                        boxShadow: langProvider.languageCode == 'en'
                            ? [BoxShadow(color: (_themePalettes[_selectedThemeIndex]['swatchColor'] as Color).withOpacity(0.35), blurRadius: 8)]
                            : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("🇬🇧", style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 6),
                            Text(
                              "English",
                              style: TextStyle(
                                color: langProvider.languageCode == 'en'
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : const Color(0xFF1E293B)),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Theme Palette Swatches (Matching profile.html)
          _buildInputLabel("🎨 Vizuálna Téma Aplikácie (Stage Palette)", isDark: isDark),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_themePalettes.length, (idx) {
                final swatch = _themePalettes[idx];
                final isSelected = _selectedThemeIndex == idx;
                return GestureDetector(
                  onTap: () => setState(() => _selectedThemeIndex = idx),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: swatch['swatchColor'] as Color,
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.3),
                        width: isSelected ? 3.5 : 1.5,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(color: (swatch['swatchColor'] as Color).withOpacity(0.6), blurRadius: 12)]
                          : null,
                    ),
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 28),

          // Widget Setting Box (Matching profile.html)
          _buildInputLabel("📱 Vzhľad Widgetu na Ploche", isDark: isDark),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFA855F7).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFA855F7).withOpacity(0.4)),
                        ),
                        child: const Center(
                          child: Text("🟪", style: TextStyle(fontSize: 20)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Vzhľad widgetu na ploche",
                              style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Zvoľ si priehľadné, biele alebo tmavé pozadie",
                              style: TextStyle(color: isDark ? Colors.white.withOpacity(0.6) : Colors.grey.shade600, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _widgetStyle,
                  dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                  underline: const SizedBox(),
                  onChanged: (val) => setState(() => _widgetStyle = val!),
                  items: const [
                    DropdownMenuItem(value: 'priesvitne', child: Text("Priesvitné")),
                    DropdownMenuItem(value: 'biele', child: Text("Biele")),
                    DropdownMenuItem(value: 'tmave', child: Text("Tmavé")),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Save All Button (Matching profile.html)
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveProfile,
              icon: const Text("💾", style: TextStyle(fontSize: 18)),
              label: Text(
                _isSaving ? "UKLADÁ SA..." : "ULOŽIŤ ZMENY PROFILU",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  letterSpacing: 0.8,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _themePalettes[_selectedThemeIndex]['swatchColor'] as Color,
                foregroundColor: Colors.white,
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. Parent Admin Section Component (Matching profile.html)
  Widget _buildParentAdminSection(AuthProvider authProvider, {required bool isDark}) {
    final langProvider = context.watch<LanguageProvider>();
    final isSk = langProvider.languageCode == 'sk';

    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.only(top: 30),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300, width: 1.5, style: BorderStyle.solid)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Admin Title Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3B82F6).withOpacity(0.2) : Colors.blue.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isDark ? const Color(0xFF3B82F6).withOpacity(0.4) : Colors.blue.shade300),
            ),
            child: Text(
              "👨‍👩‍👧 RODIČOVSKÁ SPRÁVA DOMÁCNOSTI",
              style: TextStyle(
                color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 0.8,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Create Member Form Card (Collapsible)
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.14) : Colors.grey.shade300),
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.04),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _isCreateMemberPanelOpen = !_isCreateMemberPanelOpen;
                    });
                  },
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(
                      children: [
                        const Text("➕", style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Vytvoriť Nového Člena Domácnosti",
                            style: TextStyle(
                              color: isDark ? Colors.white : const Color(0xFF1E293B),
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Icon(
                          _isCreateMemberPanelOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                          color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                          size: 26,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isCreateMemberPanelOpen) ...[
                  Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade200),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDarkTextField(_newFullNameController, "Meno a priezvisko...", isDark: isDark),
                        const SizedBox(height: 12),
                        _buildDarkTextField(_newNicknameController, "Prezývka...", isDark: isDark),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _newRole,
                          dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                          style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Dieťa', child: Text("🧒 Dieťa")),
                            DropdownMenuItem(value: 'Rodič / Mama', child: Text("👩 Rodič (Mama)")),
                            DropdownMenuItem(value: 'Rodič / Otec', child: Text("👨 Rodič (Otec)")),
                          ],
                          onChanged: (val) => setState(() => _newRole = val!),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _newAvatarKey,
                          dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                          style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'stefan', child: Text("Štefan (Rodič)")),
                            DropdownMenuItem(value: 'mirka', child: Text("Mirka (Rodič)")),
                            DropdownMenuItem(value: 'lili', child: Text("Lili (Čarodejníčka)")),
                            DropdownMenuItem(value: 'julka', child: Text("Julka (Eko-Bojovníčka)")),
                            DropdownMenuItem(value: 'olivia', child: Text("Olivia (Prieskumníčka)")),
                          ],
                          onChanged: (val) => setState(() => _newAvatarKey = val!),
                        ),
                        const SizedBox(height: 12),
                        _buildDarkTextField(_newPinController, "Vstupné Heslo / PIN...", isDark: isDark),
                        const SizedBox(height: 12),
                        _buildDarkTextField(_newBirthdateController, "Dátum Narodenia...", isDark: isDark),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _handleCreateMember,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text(
                              "Vytvoriť nového člena",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3B82F6),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Household Members List
          Text(
            isSk ? "Zoznam členov rodiny" : "Family Members List",
            style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF475569), fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: authProvider.familyMembers.length,
            itemBuilder: (context, idx) {
              final memberItem = authProvider.familyMembers[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    AvatarWidget(avatarUrl: memberItem.avatarUrl, radius: 24),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            memberItem.displayName,
                            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            memberItem.isParent
                                ? "Rodič • 🔑 ${memberItem.loginCode ?? '0000'}"
                                : "${memberItem.points} Pts • 🔑 ${memberItem.loginCode ?? '1111'}",
                            style: TextStyle(color: isDark ? Colors.white.withOpacity(0.65) : Colors.grey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_rounded, color: isDark ? Colors.white70 : const Color(0xFF475569), size: 20),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => MemberProfileScreen(member: memberItem)),
                        );
                      },
                      tooltip: "Upraviť profil",
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          // Clean Start / Reset Data Card (Parent Only)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(isDark ? 0.12 : 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🔄', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Čistý štart (Reset bodov a úloh)',
                        style: TextStyle(
                          color: isDark ? Colors.red.shade200 : Colors.red.shade800,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Vynuluj body detí a zmaž testovacie úlohy pred ostrým štartom rodiny.',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : const Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showFamilyResetDialog(context, authProvider, isDark),
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text(
                      'Otvoriť nastavenia resetu',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showFamilyResetDialog(
    BuildContext context,
    AuthProvider authProvider,
    bool isDark,
  ) async {
    bool resetPoints = true;
    bool deleteTasks = true;
    bool resetRewardRequests = true;
    bool deleteLearningData = false;
    bool isRunning = false;

    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: isDark ? BorderSide(color: Colors.white.withOpacity(0.14)) : BorderSide.none,
              ),
              title: Row(
                children: [
                  const Text('🔄 ', style: TextStyle(fontSize: 22)),
                  Expanded(
                    child: Text(
                      'Čistý štart rodiny',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vyber, čo chceš vynulovať (profily členov rodiny a PINy zostanú zachované):',
                      style: TextStyle(fontSize: 13, color: subTextColor),
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: Colors.redAccent,
                      title: Text('Body a série (streak) všetkých detí na 0', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w700)),
                      value: resetPoints,
                      onChanged: isRunning ? null : (v) => setDialogState(() => resetPoints = v ?? true),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: Colors.redAccent,
                      title: Text('Vymazať všetky úlohy a domácu výpomoc', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w700)),
                      value: deleteTasks,
                      onChanged: isRunning ? null : (v) => setDialogState(() => deleteTasks = v ?? true),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: Colors.redAccent,
                      title: Text('Vymazať žiadosti o odmeny a príspevky', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w700)),
                      value: resetRewardRequests,
                      onChanged: isRunning ? null : (v) => setDialogState(() => resetRewardRequests = v ?? true),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: Colors.redAccent,
                      title: Text('Vymazať aj testy, Creeper výzvy a knižky', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w700)),
                      value: deleteLearningData,
                      onChanged: isRunning ? null : (v) => setDialogState(() => deleteLearningData = v ?? false),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isRunning ? null : () => Navigator.of(dialogCtx).pop(),
                  child: Text('Zrušiť', style: TextStyle(color: subTextColor)),
                ),
                ElevatedButton.icon(
                  onPressed: isRunning
                      ? null
                      : () async {
                          setDialogState(() => isRunning = true);
                          try {
                            final familyId = authProvider.currentUser?.familyId ?? authProvider.currentUser?.uid ?? '';
                            if (!AppConfig.useMockData && familyId.isNotEmpty) {
                              final db = FirebaseFirestore.instance;
                              final childIds = authProvider.children.map((c) => c.uid).toSet();

                              if (resetPoints) {
                                final usersSnap = await db.collection('users').where('familyId', isEqualTo: familyId).get();
                                final batch = db.batch();
                                for (final doc in usersSnap.docs) {
                                  if ((doc.data()['role'] as String?) == 'child') {
                                    batch.update(doc.reference, {
                                      'points': 0,
                                      'streakCount': 0,
                                      'lastStreakCompletedDate': null,
                                    });
                                  }
                                }
                                await batch.commit();
                              }

                              if (deleteTasks) {
                                final tasksSnap = await db.collection('tasks').where('familyId', isEqualTo: familyId).get();
                                final batch = db.batch();
                                for (final doc in tasksSnap.docs) {
                                  batch.delete(doc.reference);
                                }
                                // Also clean up any legacy tasks linked only by assignedTo childId
                                if (childIds.isNotEmpty) {
                                  for (final cid in childIds) {
                                    final legacySnap = await db.collection('tasks').where('assignedTo', isEqualTo: cid).get();
                                    for (final doc in legacySnap.docs) {
                                      batch.delete(doc.reference);
                                    }
                                  }
                                }
                                await batch.commit();
                              }

                              if (resetRewardRequests) {
                                final reqSnap = await db.collection('reward_requests').where('familyId', isEqualTo: familyId).get();
                                final rewSnap = await db.collection('rewards').where('familyId', isEqualTo: familyId).get();
                                final batch = db.batch();
                                for (final doc in reqSnap.docs) {
                                  batch.delete(doc.reference);
                                }
                                for (final doc in rewSnap.docs) {
                                  batch.update(doc.reference, {'contributions': {}});
                                }
                                await batch.commit();
                              }

                              if (deleteLearningData) {
                                final testsSnap = await db.collection('families').doc(familyId).collection('tests').get();
                                final creeperSnap = await db.collection('families').doc(familyId).collection('creeper_quests').get();
                                final progressSnap = await db.collection('families').doc(familyId).collection('learning_progress').get();
                                final booksSnap = await db.collection('book_diary').where('familyId', isEqualTo: familyId).get();
                                final batch = db.batch();
                                for (final doc in testsSnap.docs) {
                                  batch.delete(doc.reference);
                                }
                                for (final doc in creeperSnap.docs) {
                                  batch.delete(doc.reference);
                                }
                                for (final doc in progressSnap.docs) {
                                  batch.delete(doc.reference);
                                }
                                for (final doc in booksSnap.docs) {
                                  batch.delete(doc.reference);
                                }
                                await batch.commit();
                              }
                            }

                            await authProvider.loadChildren();
                            await authProvider.reloadCurrentUser();

                            if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✅ Čistý štart hotový! Môžeš začať nanovo.'),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                            }
                          } catch (e) {
                            if (dialogCtx.mounted) setDialogState(() => isRunning = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Chyba resetu: $e'), backgroundColor: Colors.redAccent),
                              );
                            }
                          }
                        },
                  icon: isRunning
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.delete_sweep_rounded),
                  label: const Text('Resetovať', style: TextStyle(fontWeight: FontWeight.w900)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildInputLabel(String text, {required bool isDark}) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: isDark ? Colors.white70 : const Color(0xFF475569),
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
      ),
    );
  }

  Widget _buildDarkTextField(TextEditingController controller, String hint, {required bool isDark}) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 14),
      decoration: InputDecoration(
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade100,
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white.withOpacity(0.3) : Colors.grey.shade400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.18) : Colors.grey.shade300),
        ),
      ),
    );
  }

  Widget _buildIdeaTag(String label, {required bool isDark}) {
    return GestureDetector(
      onTap: () {
        _requestPromptController.text = label;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.1) : Colors.purple.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.2) : Colors.purple.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF4C1D95), fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
