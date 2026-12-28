import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../providers/auth_provider.dart';
import 'register_screen.dart';
import 'qr_scanner_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _familyCodeController = TextEditingController();
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isCodeLogin = false; // Default to email login for parents and green test suite

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _familyCodeController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (_isCodeLogin) {
        await authProvider.loginWithCode(
          _familyCodeController.text.trim(),
          _codeController.text.trim(),
        );
      } else {
        await authProvider.login(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      }

      if (mounted && authProvider.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authProvider.errorMessage!),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _loginQuick(String email, String password, {String? familyCode, String? code}) {
    if (code != null) {
      setState(() {
        _isCodeLogin = true;
        _familyCodeController.text = familyCode ?? 'DURC9X';
        _codeController.text = code;
      });
    } else {
      setState(() {
        _isCodeLogin = false;
        _emailController.text = email;
        _passwordController.text = password;
      });
    }
    _submit();
  }

  void _startQrScan() async {
    final scannedData = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    
    if (scannedData != null && scannedData.contains(':')) {
      final parts = scannedData.split(':');
      if (parts.length == 2) {
        final familyCode = parts[0].trim();
        final personalCode = parts[1].trim();
        
        setState(() {
          _isCodeLogin = true;
          _familyCodeController.text = familyCode;
          _codeController.text = personalCode;
        });
        
        _submit();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final authProvider = context.watch<AuthProvider>();
    final langProvider = context.watch<LanguageProvider>();
    final t = langProvider.translate;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE8EAF6), Color(0xFFC5CAE9)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Language Selector
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.5),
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
                              foregroundColor: langProvider.languageCode == 'sk' ? AppColors.parentPrimary : AppColors.textLight,
                            ),
                            child: const Text("🇸🇰 SK", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                          const Text("|", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          TextButton(
                            onPressed: () => langProvider.setLanguage('en'),
                            style: TextButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              foregroundColor: langProvider.languageCode == 'en' ? AppColors.parentPrimary : AppColors.textLight,
                            ),
                            child: const Text("🇬🇧 EN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Icon Logo
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.task_alt_rounded,
                      size: 64,
                      color: AppColors.parentPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t('app_title'),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('signup_parent_subtitle'),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textLight,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Mode Switcher Card
                  Container(
                    width: size.width > 500 ? 450 : double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          authProvider.isMockMode ? Icons.star_outline_rounded : Icons.cloud_done_rounded,
                          color: authProvider.isMockMode ? AppColors.childPrimary : AppColors.parentPrimary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                t('mode_selector_label'),
                                style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                authProvider.isMockMode ? t('mode_demo') : t('mode_production'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: authProvider.isMockMode ? AppColors.childPrimary : AppColors.parentPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: !authProvider.isMockMode,
                          activeColor: AppColors.parentPrimary,
                          activeTrackColor: AppColors.parentPrimary.withOpacity(0.2),
                          inactiveThumbColor: AppColors.childPrimary,
                          inactiveTrackColor: AppColors.childPrimary.withOpacity(0.2),
                          onChanged: (val) async {
                            final notificationService = Provider.of<NotificationService>(context, listen: false);
                            await authProvider.switchMode(!val, notificationService: notificationService);
                            if (mounted && authProvider.errorMessage != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(authProvider.errorMessage!),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  // Login Form Card
                  Container(
                    width: size.width > 500 ? 450 : double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t('login_title'),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          
                          // Toggle selector
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() => _isCodeLogin = true),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: _isCodeLogin ? AppColors.childPrimary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        t('login_with_code_btn'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: _isCodeLogin ? Colors.white : AppColors.textLight,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() => _isCodeLogin = false),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: !_isCodeLogin ? AppColors.parentPrimary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        t('login_with_email_btn'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: !_isCodeLogin ? Colors.white : AppColors.textLight,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          
                          if (_isCodeLogin) ...[
                            // Family Code field
                            TextFormField(
                              controller: _familyCodeController,
                              textCapitalization: TextCapitalization.characters,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2),
                              maxLength: 20,
                              decoration: InputDecoration(
                                labelText: t('family_code_input_label'),
                                hintText: "DURC9X",
                                counterText: "",
                                prefixIcon: const Icon(Icons.group_rounded),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (val) {
                                if (val.contains(':')) {
                                  final parts = val.split(':');
                                  if (parts.length >= 2) {
                                    _familyCodeController.text = parts[0].trim().toUpperCase();
                                    _codeController.text = parts[1].trim();
                                  }
                                }
                              },
                              validator: (val) {
                                final clean = val?.trim() ?? '';
                                if (clean.isEmpty) return t('family_code_input_label');
                                if (clean.contains(':')) return null;
                                if (clean.length < 3) return t('family_code_input_label');
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Personal Code field
                            TextFormField(
                              controller: _codeController,
                              keyboardType: TextInputType.text,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 6),
                              maxLength: 20,
                              decoration: InputDecoration(
                                labelText: t('personal_code_input_label'),
                                hintText: "999999 alebo 123456",
                                counterText: "",
                                prefixIcon: const Icon(Icons.key_rounded),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (val) {
                                if (val.contains(':')) {
                                  final parts = val.split(':');
                                  if (parts.length >= 2) {
                                    _familyCodeController.text = parts[0].trim().toUpperCase();
                                    _codeController.text = parts[1].trim();
                                  }
                                }
                              },
                              validator: (val) {
                                final clean = val?.trim() ?? '';
                                if (clean.isEmpty) return t('code_login_hint');
                                if (clean.length < 3) return t('code_login_hint');
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Text(
                              langProvider.languageCode == 'sk'
                                  ? "💡 Na PC môžete zadať Kód rodiny a Osobný kód, alebo skopírovaný QR kód vo formáte KÓD_RODINY:OSOBNÝ_KÓD."
                                  : "💡 On PC, enter Family Code and Personal Code, or paste QR code string in FAMILY_CODE:PERSONAL_CODE format.",
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                          ] else ...[
                            // Email field
                            TextFormField(
                              key: const ValueKey('email_field'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: t('email_label'),
                                prefixIcon: const Icon(Icons.email_outlined),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.isEmpty) return t('email_required');
                                if (!val.contains('@')) return t('email_invalid');
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            
                            // Password field
                            TextFormField(
                              key: const ValueKey('password_field'),
                              controller: _passwordController,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: t('password_label'),
                                prefixIcon: const Icon(Icons.lock_outlined),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.isEmpty) return t('password_required');
                                if (val.length < 6) return t('password_short');
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                          ],
                          
                          // Submit Button
                          authProvider.isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : ElevatedButton(
                                  onPressed: _submit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _isCodeLogin ? AppColors.childPrimary : AppColors.parentPrimary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: Text(
                                    t('login_btn'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                          
                          if (_isCodeLogin) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _startQrScan,
                              icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.childPrimary),
                              label: Text(
                                langProvider.languageCode == 'sk' ? "Prihlásiť sa cez QR kód" : "Login with QR Code",
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.childPrimary),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.childPrimary, width: 1.5),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ],
                          
                          const SizedBox(height: 16),
                          
                          // Register Toggle (only shown for parent email login)
                          if (!_isCodeLogin)
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  t('new_to_app'),
                                  style: const TextStyle(color: AppColors.textLight),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const RegisterScreen(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    t('create_account_link'),
                                    style: const TextStyle(
                                      color: AppColors.parentPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quick login (for testing in Mock Mode)
                  if (authProvider.isMockMode)
                    Container(
                      width: size.width > 500 ? 450 : double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Text(
                            t('quick_login_title'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              OutlinedButton(
                                onPressed: () => _loginQuick('', '', familyCode: 'DURC9X', code: '999999'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.parentPrimary,
                                  side: const BorderSide(color: AppColors.parentPrimary),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text("Rodič QR (DURC9X : 999999)"),
                              ),
                              OutlinedButton(
                                onPressed: () => _loginQuick('', '', familyCode: 'DURC9X', code: '111111'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.childPrimary,
                                  side: const BorderSide(color: AppColors.childPrimary),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text("Alex (111111)"),
                              ),
                              OutlinedButton(
                                onPressed: () => _loginQuick('', '', familyCode: 'DURC9X', code: '222222'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.kidsPink,
                                  side: const BorderSide(color: AppColors.kidsPink),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text("Emma (222222)"),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
