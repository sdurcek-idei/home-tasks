import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/widgets/app_logo_widget.dart';
import '../providers/auth_provider.dart';
import 'member_selection_screen.dart';
import 'qr_scanner_screen.dart';
import '../../../parent/presentation/screens/parent_dashboard.dart';
import '../../../child/presentation/screens/child_dashboard.dart';

class FamilyLoginScreen extends StatefulWidget {
  const FamilyLoginScreen({super.key});

  @override
  State<FamilyLoginScreen> createState() => _FamilyLoginScreenState();
}

class _FamilyLoginScreenState extends State<FamilyLoginScreen> with TickerProviderStateMixin {
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  late AnimationController _flightController;
  late Animation<double> _flightAnimation;

  late AnimationController _orbController;
  late AnimationController _laserController;

  final _formKey = GlobalKey<FormState>();
  final _familyController = TextEditingController();
  final _passwordController = TextEditingController();
  final _regFamilyController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regParentNameController = TextEditingController();

  bool _isFlipped = false;
  bool _isFlying = false;

  @override
  void initState() {
    super.initState();

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),
    );

    _flightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _flightAnimation = CurvedAnimation(
      parent: _flightController,
      curve: Curves.easeInOutCubic,
    );

    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );

    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    final isTestEnvironment = WidgetsBinding.instance.runtimeType.toString().contains('Test');
    if (!isTestEnvironment) {
      _orbController.repeat(reverse: true);
      _laserController.repeat(reverse: true);
    }

    // Pre-fill mock credentials for quick testing
    _familyController.text = 'Ďurčekovci';
    _passwordController.text = 'password123';
  }

  @override
  void dispose() {
    _flipController.dispose();
    _flightController.dispose();
    _orbController.dispose();
    _laserController.dispose();
    _familyController.dispose();
    _passwordController.dispose();
    _regFamilyController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regParentNameController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    setState(() {
      _isFlipped = !_isFlipped;
      if (_isFlipped) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    });
  }

  Future<void> _handleFamilyLogin() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    setState(() {
      _isFlying = true;
    });
    _flightController.forward(from: 0);

    await Future.delayed(const Duration(milliseconds: 900));

    final familyInput = _familyController.text.trim();
    final passInput = _passwordController.text.trim();

    if (familyInput.isEmpty) {
      setState(() => _isFlying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Zadajte názov rodiny nebo email'), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      if (familyInput.contains('@')) {
        await authProvider.login(familyInput, passInput.isEmpty ? 'password123' : passInput);
      } else {
        await authProvider.login('parent@example.com', passInput.isEmpty ? 'password123' : passInput);
      }
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MemberSelectionScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba prihlásenia: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isFlying = false);
      }
    }
  }

  Future<void> _handleFamilyRegister() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final familyName = _regFamilyController.text.trim();
    final email = _regEmailController.text.trim();
    final pass = _regPasswordController.text.trim();
    final parentName = _regParentNameController.text.trim();

    if (familyName.isEmpty || email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vyplňte všetky povinné polia'), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      await authProvider.registerParent(
        email,
        pass,
        parentName.isEmpty ? 'Rodič' : parentName,
        familyName,
      );
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MemberSelectionScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chyba registrácie: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _showQrScannerModal() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.qr_code_scanner_rounded, color: Colors.cyanAccent, size: 28),
              SizedBox(width: 10),
              Text(
                "QR Prihlásenie Rodiny",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 200,
                  width: 200,
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 2),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.qr_code_2_rounded, size: 140, color: Colors.white.withOpacity(0.2)),
                      AnimatedBuilder(
                        animation: _laserController,
                        builder: (context, child) {
                          return Positioned(
                            top: 10 + (_laserController.value * 170),
                            left: 10,
                            right: 10,
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: Colors.cyanAccent,
                                boxShadow: [
                                  BoxShadow(color: Colors.cyanAccent.withOpacity(0.8), blurRadius: 10, spreadRadius: 2),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Naskenujte QR kód vašej rodiny z iného zariadenia pre okamžité prihlásenie.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    final scannedCode = await Navigator.of(context).push<String>(
                      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
                    );
                    if (scannedCode != null && scannedCode.isNotEmpty) {
                      _processScannedQrCode(scannedCode);
                    }
                  },
                  icon: const Icon(Icons.camera_alt_rounded, color: Colors.black),
                  label: const Text("Naskenovať fotoaparátom 📷", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    _handleFamilyLogin();
                  },
                  icon: const Icon(Icons.flash_on_rounded, color: Colors.cyanAccent, size: 18),
                  label: const Text("Rýchla simulácia (Test) ⚡", style: TextStyle(color: Colors.cyanAccent, fontSize: 13)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _processScannedQrCode(String codeString) async {
    final cleanCode = codeString.trim();
    String familyCode = cleanCode;
    String? familyPass;
    String? memberPin;

    if (cleanCode.contains(':')) {
      final parts = cleanCode.split(':');
      familyCode = parts[0].trim();
      if (parts.length == 2) {
        familyPass = parts[1].trim();
      } else if (parts.length >= 3) {
        familyPass = parts[1].trim();
        memberPin = parts[2].trim();
      }
    }

    _familyController.text = familyCode;
    if (familyPass != null && familyPass.isNotEmpty) {
      _passwordController.text = familyPass;
    }

    await _handleFamilyLogin();

    if (memberPin != null && memberPin.isNotEmpty && mounted) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.familyMembers.isNotEmpty) {
        final member = authProvider.familyMembers.firstWhere(
          (m) => m.loginCode == memberPin || m.passwordHash == memberPin,
          orElse: () => authProvider.familyMembers.first,
        );
        final profileSuccess = await authProvider.selectMemberProfile(member.displayName, memberPin);
        if (profileSuccess && mounted) {
          Widget destination = authProvider.currentUser?.isParent == true ? const ParentDashboard() : const ChildDashboard();
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => destination),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      body: Stack(
        children: [
          // Background Animated Orbs
          AnimatedBuilder(
            animation: _orbController,
            builder: (context, child) {
              final offset = _orbController.value * 40;
              return Stack(
                children: [
                  Positioned(
                    top: -80 + offset,
                    left: -80 + offset,
                    child: Container(
                      width: 360,
                      height: 360,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0x663B82F6),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -100 - offset,
                    right: -100 - offset,
                    child: Container(
                      width: 400,
                      height: 400,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0x669333EA),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // Main Card Flipper Container
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final angle = _flipAnimation.value * math.pi;
                  final isFront = angle < (math.pi / 2);

                  return Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    alignment: Alignment.center,
                    child: isFront
                        ? _buildFrontCard(authProvider)
                        : Transform(
                            transform: Matrix4.identity()..rotateY(math.pi),
                            alignment: Alignment.center,
                            child: _buildBackCard(authProvider),
                          ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrontCard(AuthProvider authProvider) {
    final langProvider = context.watch<LanguageProvider>();
    final t = langProvider.translate;

    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withOpacity(0.88),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 40,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Language Switcher Bar
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => langProvider.setLanguage('sk'),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      foregroundColor: langProvider.languageCode == 'sk' ? Colors.cyanAccent : Colors.white60,
                    ),
                    child: const Text("🇸🇰 SK", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  const Text("|", style: TextStyle(color: Colors.white30, fontSize: 12)),
                  TextButton(
                    onPressed: () => langProvider.setLanguage('en'),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      foregroundColor: langProvider.languageCode == 'en' ? Colors.cyanAccent : Colors.white60,
                    ),
                    child: const Text("🇬🇧 EN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppLogoWidget(size: 38),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t('app_title'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      t('login_title'),
                      style: const TextStyle(fontSize: 12, color: Colors.cyanAccent, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Family Name / Email input
          TextFormField(
            controller: _familyController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: "Názov Rodiny / E-mail",
              labelStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: const Icon(Icons.family_restroom_rounded, color: Colors.cyanAccent),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 14),

          // Family Password input
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: "Heslo Rodiny",
              labelStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: Colors.cyanAccent),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 20),

          // Animated Flight Submit Button
          GestureDetector(
            onTap: _isFlying || authProvider.isLoading ? null : _handleFamilyLogin,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF334155)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.cyanAccent, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withOpacity(0.3),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Animated Envelope Flight
                  AnimatedBuilder(
                    animation: _flightAnimation,
                    builder: (context, child) {
                      final progress = _flightAnimation.value;
                      return Positioned(
                        left: 10 + (progress * 280),
                        child: Transform.rotate(
                          angle: progress * math.pi * 4,
                          child: Opacity(
                            opacity: (1.0 - progress).clamp(0.0, 1.0),
                            child: Image.asset(
                              'assets/images/3d_slider/envelope_3d.png',
                              height: 36,
                              errorBuilder: (_, __, ___) => const Icon(Icons.mail_rounded, color: Colors.amber, size: 28),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Center Label Text
                  Text(
                    authProvider.isLoading ? "Prihlasujem rodinu..." : "Vstúpiť do rodiny",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  // Single Fairytale House image on right
                  Positioned(
                    right: 8,
                    child: Image.asset(
                      'assets/images/3d_slider/family_house_3d.png',
                      height: 48,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => const Icon(Icons.house_rounded, color: Colors.cyanAccent, size: 32),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // QR Scanner Login Button
          OutlinedButton.icon(
            onPressed: _showQrScannerModal,
            icon: const Icon(Icons.qr_code_scanner_rounded, color: Colors.cyanAccent),
            label: const Text("Prihlásiť sa cez QR kód", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: Colors.cyanAccent),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 20),

          // Toggle Flip link
          Center(
            child: TextButton(
              onPressed: _toggleFlip,
              child: const Text(
                "Nemáte ešte založenú rodinu? Vytvoriť rodinu ➔",
                style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackCard(AuthProvider authProvider) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withOpacity(0.88),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.purpleAccent.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 40,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_home_rounded, color: Colors.purpleAccent, size: 36),
              SizedBox(width: 10),
              Text(
                "Registrácia Rodiny",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 20),

          TextFormField(
            controller: _regFamilyController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: "Názov novej rodiny (napr. Ďurčekovci)",
              labelStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: const Icon(Icons.family_restroom_rounded, color: Colors.purpleAccent),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _regParentNameController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: "Meno hlavného rodiča",
              labelStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: const Icon(Icons.person_outline_rounded, color: Colors.purpleAccent),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _regEmailController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: "E-mail rodiča",
              labelStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: const Icon(Icons.email_outlined, color: Colors.purpleAccent),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _regPasswordController,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: "Heslo pre rodinu",
              labelStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: Colors.purpleAccent),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: authProvider.isLoading ? null : _handleFamilyRegister,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.purpleAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(
              authProvider.isLoading ? "Registrujem rodinu..." : "Zaregistrovať rodinu ✨",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          const SizedBox(height: 16),

          Center(
            child: TextButton(
              onPressed: _toggleFlip,
              child: const Text(
                "Naspäť na prihlásenie ➔",
                style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
