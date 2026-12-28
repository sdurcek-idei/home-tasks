import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import 'family_login_screen.dart';
import '../../../parent/presentation/screens/parent_dashboard.dart';
import '../../../child/presentation/screens/child_dashboard.dart';

class CharacterModel {
  final String id;
  final String name;
  final String img;
  final Color cardBg;
  final bool isParent;

  const CharacterModel({
    required this.id,
    required this.name,
    required this.img,
    required this.cardBg,
    this.isParent = false,
  });
}

class MemberSelectionScreen extends StatefulWidget {
  const MemberSelectionScreen({super.key});

  @override
  State<MemberSelectionScreen> createState() => _MemberSelectionScreenState();
}

class _MemberSelectionScreenState extends State<MemberSelectionScreen>
    with SingleTickerProviderStateMixin {
  final List<CharacterModel> _characters = const [
    CharacterModel(
      id: 'stefan',
      name: 'ŠTEFAN',
      img: 'assets/images/3d_slider/stefan_3d.png',
      cardBg: Color(0xFF3B82F6),
      isParent: true,
    ),
    CharacterModel(
      id: 'lili',
      name: 'LILI',
      img: 'assets/images/3d_slider/lili_3d.png',
      cardBg: Color(0xFF9333EA),
      isParent: false,
    ),
    CharacterModel(
      id: 'julka',
      name: 'JULKA',
      img: 'assets/images/3d_slider/julka_3d.png',
      cardBg: Color(0xFF06B6D4),
      isParent: false,
    ),
    CharacterModel(
      id: 'olivia',
      name: 'OLIVIA',
      img: 'assets/images/3d_slider/olivia_3d.png',
      cardBg: Color(0xFF881337),
      isParent: false,
    ),
    CharacterModel(
      id: 'mirka',
      name: 'MIRKA',
      img: 'assets/images/3d_slider/mirka_3d.png',
      cardBg: Color(0xFF059669),
      isParent: true,
    ),
  ];

  int _currentIndex = 0;
  bool _isPassOpen = false;
  bool _isSubmitting = false;
  final TextEditingController _passController = TextEditingController();
  final FocusNode _passFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _passController.dispose();
    _passFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _nextProfile() {
    setState(() {
      _currentIndex = (_currentIndex + 1) % _characters.length;
      _isPassOpen = false;
      _passController.clear();
    });
  }

  void _prevProfile() {
    setState(() {
      _currentIndex = (_currentIndex - 1 + _characters.length) % _characters.length;
      _isPassOpen = false;
      _passController.clear();
    });
  }

  void _togglePassUnroll() {
    setState(() {
      _isPassOpen = !_isPassOpen;
    });
    if (_isPassOpen) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _passFocusNode.requestFocus();
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
            );
          }
        }
      });
    }
  }

  Future<void> _handleProfileLogin() async {
    final activeChar = _characters[_currentIndex];
    final pin = _passController.text.trim();

    setState(() {
      _isSubmitting = true;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.selectMemberProfile(activeChar.id, pin);

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (success) {
      final user = authProvider.currentUser;
      if (user != null) {
        Widget destination = user.isParent ? const ParentDashboard() : const ChildDashboard();
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, animation, __) => FadeTransition(
              opacity: animation,
              child: destination,
            ),
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      }
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage!),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  static const List<Color> _paletteColors = [
    Color(0xFF059669), // 0: Emerald
    Color(0xFF7E22CE), // 1: Purple
    Color(0xFFD97706), // 2: Amber
    Color(0xFF0284C7), // 3: Cyan
    Color(0xFFC026D3), // 4: Violet
    Color(0xFF3B82F6), // 5: Blue
  ];

  Color _getCharCardBg(CharacterModel char, AuthProvider authProvider) {
    final searchName = char.id.toLowerCase();
    for (final m in authProvider.familyMembers) {
      if (m.displayName.toLowerCase().contains(searchName)) {
        if (m.themeIndex != null && m.themeIndex! >= 0 && m.themeIndex! < _paletteColors.length) {
          return _paletteColors[m.themeIndex!];
        }
      }
    }
    final cur = authProvider.currentUser;
    if (cur != null && cur.displayName.toLowerCase().contains(searchName)) {
      if (cur.themeIndex != null && cur.themeIndex! >= 0 && cur.themeIndex! < _paletteColors.length) {
        return _paletteColors[cur.themeIndex!];
      }
    }
    return char.cardBg;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final activeChar = _characters[_currentIndex];
    final activeCardBg = _getCharCardBg(activeChar, authProvider);
    final size = MediaQuery.of(context).size;
    final cardHeight = size.height > 750 ? 520.0 : size.height * 0.58;

    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: isDark ? const Color(0xFF0D0F18) : const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Ambient Glowing Orbs Background
          Positioned(
            top: -60,
            left: -40,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: activeCardBg.withOpacity(0.35),
                boxShadow: [
                  BoxShadow(
                    color: activeCardBg.withOpacity(0.35),
                    blurRadius: 100,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            right: -50,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: activeCardBg.withOpacity(0.25),
                boxShadow: [
                  BoxShadow(
                    color: activeCardBg.withOpacity(0.25),
                    blurRadius: 120,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  // Header Bar (Top Right Logout Link)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // App title badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.family_restroom, color: Colors.white, size: 18),
                              SizedBox(width: 8),
                              Text(
                                "Výber člena rodiny",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Logout Link Button (Explicit navigation back to FamilyLoginScreen)
                        InkWell(
                          onTap: () async {
                            final authProvider = Provider.of<AuthProvider>(context, listen: false);
                            await authProvider.logout();
                            if (context.mounted) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const FamilyLoginScreen()),
                                (route) => false,
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withOpacity(0.2)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("🔒 ", style: TextStyle(fontSize: 13)),
                                Text(
                                  "Odhlásiť",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Main Poster Stage Container (Character Cutout Pops OUT)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.fastOutSlowIn,
                        width: size.width > 900 ? 880 : size.width - 32,
                        height: cardHeight,
                        decoration: BoxDecoration(
                          color: activeCardBg,
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.7),
                              blurRadius: 50,
                              offset: const Offset(0, 25),
                            ),
                          ],
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // 1. Giant 3D Text Background
                            Positioned(
                              top: 35,
                              left: 0,
                              right: 0,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 400),
                                child: Text(
                                  activeChar.name,
                                  key: ValueKey(activeChar.id),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: size.width > 600 ? 110 : 64,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 4.0,
                                    color: Colors.white.withOpacity(0.95),
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.12),
                                        blurRadius: 30,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // 2. Center Floor Shadow under active character's feet
                            Positioned(
                              bottom: 70,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  width: 240,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.rectangle,
                                    borderRadius: BorderRadius.all(Radius.elliptical(120, 16)),
                                    gradient: RadialGradient(
                                      colors: [
                                        Color.fromRGBO(0, 0, 0, 0.55),
                                        Colors.transparent,
                                      ],
                                      stops: [0.0, 0.75],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // 3. 3D Track for Figurines (Character sits above bottom controls)
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              bottom: 140,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.bottomCenter,
                                children: List.generate(_characters.length, (index) {
                                  final char = _characters[index];
                                  int diff = index - _currentIndex;
                                  final total = _characters.length;

                                  if (diff > total / 2) diff -= total;
                                  if (diff < -total / 2) diff += total;

                                  final isSelected = diff == 0;
                                  final double spacing = size.width > 600 ? 180.0 : 110.0;
                                  final double translateX = diff * spacing;
                                  final double scale = isSelected ? 1.30 : 0.45;
                                  final double opacity = isSelected
                                      ? 1.0
                                      : (diff.abs() == 1 ? 0.75 : 0.2);

                                  return AnimatedPositioned(
                                    duration: const Duration(milliseconds: 550),
                                    curve: Curves.fastOutSlowIn,
                                    left: (size.width > 900 ? 880 : size.width - 32) / 2 - 120 + translateX,
                                    bottom: isSelected ? 30 : 0,
                                    child: GestureDetector(
                                      onTap: () {
                                        if (_currentIndex != index) {
                                          setState(() {
                                            _currentIndex = index;
                                            _isPassOpen = false;
                                            _passController.clear();
                                          });
                                        } else {
                                          _togglePassUnroll();
                                        }
                                      },
                                      child: AnimatedScale(
                                        duration: const Duration(milliseconds: 550),
                                        curve: Curves.fastOutSlowIn,
                                        scale: scale,
                                        child: AnimatedOpacity(
                                          duration: const Duration(milliseconds: 400),
                                          opacity: opacity,
                                          child: SizedBox(
                                            width: 240,
                                            height: cardHeight * 0.75,
                                            child: Image.asset(
                                              char.img,
                                              fit: BoxFit.contain,
                                              alignment: Alignment.bottomCenter,
                                              filterQuality: FilterQuality.high,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),

                            // 4. Bottom Controls Container (Positioned at bottom of card)
                            Positioned(
                              bottom: 16,
                              left: 16,
                              right: 16,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Controls Row
                                  Row(
                                    children: [
                                      // Prev Arrow Button
                                      InkWell(
                                        onTap: _prevProfile,
                                        borderRadius: BorderRadius.circular(30),
                                        child: Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.22),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white.withOpacity(0.4)),
                                          ),
                                          child: const Center(
                                            child: Text("❮", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),

                                      // Next Arrow Button
                                      InkWell(
                                        onTap: _nextProfile,
                                        borderRadius: BorderRadius.circular(30),
                                        child: Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.22),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white.withOpacity(0.4)),
                                          ),
                                          child: const Center(
                                            child: Text("❯", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),

                                      // Select Profile Button
                                      Expanded(
                                        child: InkWell(
                                          onTap: _togglePassUnroll,
                                          borderRadius: BorderRadius.circular(30),
                                          child: Container(
                                            height: 46,
                                            padding: const EdgeInsets.symmetric(horizontal: 16),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(30),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withOpacity(0.3),
                                                  blurRadius: 20,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: const Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Text("🔑 ", style: TextStyle(fontSize: 15)),
                                                Text(
                                                  "Vybrať profil",
                                                  style: TextStyle(
                                                    color: Color(0xFF0F172A),
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Unrolling PIN Password Container
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 400),
                                    curve: Curves.fastOutSlowIn,
                                    child: _isPassOpen
                                        ? GestureDetector(
                                            onTap: () {}, // absorb taps inside container
                                            behavior: HitTestBehavior.opaque,
                                            child: Container(
                                              margin: const EdgeInsets.only(top: 14),
                                              padding: const EdgeInsets.all(16),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0F172A).withOpacity(0.92),
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(color: Colors.white.withOpacity(0.3)),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.6),
                                                    blurRadius: 25,
                                                    offset: const Offset(0, 10),
                                                  ),
                                                ],
                                              ),
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(20),
                                                child: BackdropFilter(
                                                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        "ZADAJTE HESLO PRE ${activeChar.name}:",
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w800,
                                                          color: Colors.white.withOpacity(0.95),
                                                          letterSpacing: 0.6,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 10),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: SizedBox(
                                                              height: 44,
                                                              child: TextField(
                                                                controller: _passController,
                                                                focusNode: _passFocusNode,
                                                                obscureText: true,
                                                                style: const TextStyle(color: Colors.white, fontSize: 14),
                                                                decoration: InputDecoration(
                                                                  hintText: "Heslo pre ${activeChar.name}...",
                                                                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
                                                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                                                  filled: true,
                                                                  fillColor: Colors.white.withOpacity(0.18),
                                                                  border: OutlineInputBorder(
                                                                    borderRadius: BorderRadius.circular(12),
                                                                    borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                                                                  ),
                                                                  focusedBorder: OutlineInputBorder(
                                                                    borderRadius: BorderRadius.circular(12),
                                                                    borderSide: const BorderSide(color: Colors.white, width: 1.5),
                                                                  ),
                                                                ),
                                                                onSubmitted: (_) => _handleProfileLogin(),
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 8),
                                                          SizedBox(
                                                            height: 44,
                                                            child: ElevatedButton(
                                                              onPressed: _isSubmitting ? null : _handleProfileLogin,
                                                              style: ElevatedButton.styleFrom(
                                                                backgroundColor: Colors.white,
                                                                foregroundColor: const Color(0xFF0F172A),
                                                                shape: RoundedRectangleBorder(
                                                                  borderRadius: BorderRadius.circular(12),
                                                                ),
                                                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                                                elevation: 4,
                                                              ),
                                                              child: _isSubmitting
                                                                  ? const SizedBox(
                                                                      width: 20,
                                                                      height: 20,
                                                                      child: CircularProgressIndicator(strokeWidth: 2),
                                                                    )
                                                                  : const Text(
                                                                      "Vstúpiť 🚀",
                                                                      style: TextStyle(
                                                                        fontWeight: FontWeight.w800,
                                                                        fontSize: 13,
                                                                      ),
                                                                    ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
