import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/utils/avatar_helper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/avatar_selector.dart';
import '../../../auth/presentation/widgets/avatar_widget.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/screens/member_profile_screen.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ManageKidsScreen extends StatefulWidget {
  const ManageKidsScreen({super.key});

  @override
  State<ManageKidsScreen> createState() => _ManageKidsScreenState();
}

class _ManageKidsScreenState extends State<ManageKidsScreen> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _selectedAvatarUrl = getPresetAvatarUrl(presetAvatars.first);
  String _selectedRole = 'child'; // 'child' or 'parent'

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit(String Function(String) t) async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (_selectedRole == 'child') {
        await authProvider.registerChild(
          _nameController.text.trim(),
          avatarUrl: _selectedAvatarUrl,
        );
      } else {
        await authProvider.registerCoParent(
          _nameController.text.trim(),
          avatarUrl: _selectedAvatarUrl,
        );
      }

      if (mounted) {
        if (authProvider.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(authProvider.errorMessage!),
              backgroundColor: Colors.redAccent,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_selectedRole == 'child' 
                  ? t('child_registered_success') 
                  : t('co_parent_registered_success')),
              backgroundColor: AppColors.approved,
            ),
          );
          _nameController.clear();
          setState(() {
            _selectedAvatarUrl = getPresetAvatarUrl(presetAvatars.first);
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser != null) {
      return MemberProfileScreen(member: currentUser);
    }

    final langProvider = context.watch<LanguageProvider>();
    final t = langProvider.translate;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          langProvider.languageCode == 'sk' ? 'Členovia rodiny' : 'Family Members',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.parentGradient,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Family Code Card
            if (authProvider.familyCode != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.blue, Color(0xFF1E88E5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.2),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white24,
                      radius: 24,
                      child: Icon(Icons.family_restroom_rounded, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authProvider.familyName != null ? "Rodina ${authProvider.familyName}" : "Naša rodina",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Kód rodiny: ${authProvider.familyCode}",
                            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.white),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: authProvider.familyCode!)).then((_) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                langProvider.languageCode == 'sk' 
                                    ? 'Kód rodiny bol skopírovaný do schránky' 
                                    : 'Family code copied to clipboard'
                              ),
                              backgroundColor: Colors.blue.shade800,
                            ),
                          );
                        });
                      },
                      tooltip: langProvider.languageCode == 'sk' ? 'Kopírovať kód' : 'Copy code',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Parents list section
            if (authProvider.familyMembers.isNotEmpty) ...[
              Text(
                t('parents_section_title'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
              ),
              const SizedBox(height: 12),
              ...authProvider.familyMembers
                  .where((m) => m.role == 'parent')
                  .map((parentMember) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: Row(
                          children: [
                            AvatarWidget(
                              avatarUrl: parentMember.avatarUrl,
                              radius: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          parentMember.displayName + 
                                              (parentMember.uid == authProvider.currentUser?.uid 
                                                  ? " (Ja)" 
                                                  : ""),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: AppColors.textDark,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade50,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          langProvider.languageCode == 'sk' ? 'Rodič' : 'Parent',
                                          style: TextStyle(color: Colors.blue.shade700, fontSize: 9, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (parentMember.loginCode != null && parentMember.uid != authProvider.currentUser?.uid) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          "🔑 ${parentMember.loginCode}",
                                          style: const TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(width: 6),
                                        GestureDetector(
                                          onTap: () {
                                            Clipboard.setData(ClipboardData(text: parentMember.loginCode!)).then((_) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text("Kód bol skopírovaný"),
                                                  backgroundColor: AppColors.parentPrimary,
                                                ),
                                              );
                                            });
                                          },
                                          child: const Icon(Icons.copy_rounded, size: 14, color: AppColors.parentPrimary),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.person_pin_rounded, color: AppColors.parentPrimary, size: 22),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => MemberProfileScreen(member: parentMember)),
                                    );
                                  },
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: "Zobraziť 3D Profil",
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.parentPrimary, size: 22),
                                  onPressed: () async {
                                    final authProvider = Provider.of<AuthProvider>(context, listen: false);
                                    if (parentMember.loginCode == null || parentMember.loginCode!.isEmpty) {
                                      await authProvider.ensureLoginCode(parentMember);
                                      final updatedMember = authProvider.familyMembers.firstWhere((m) => m.uid == parentMember.uid, orElse: () => parentMember);
                                      if (context.mounted) {
                                        _showMemberQrDialog(context, updatedMember);
                                      }
                                    } else {
                                      _showMemberQrDialog(context, parentMember);
                                    }
                                  },
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: "Zobraziť QR kód",
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Colors.blueGrey, size: 20),
                                  onPressed: () => _editParent(context, parentMember, t),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: t('edit_btn'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ))
                  .toList(),
              const SizedBox(height: 24),
            ],

            // Register form container
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5)),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t('add_member_title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // Role selection toggle
                    Text(
                      t('member_role_label'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => setState(() => _selectedRole = 'child'),
                            icon: const Icon(Icons.child_care_rounded),
                            label: Text(t('role_child')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _selectedRole == 'child' ? AppColors.childPrimary : Colors.grey.shade200,
                              foregroundColor: _selectedRole == 'child' ? Colors.white : AppColors.textLight,
                              elevation: _selectedRole == 'child' ? 2 : 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => setState(() => _selectedRole = 'parent'),
                            icon: const Icon(Icons.supervisor_account_rounded),
                            label: Text(t('role_parent')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _selectedRole == 'parent' ? AppColors.parentPrimary : Colors.grey.shade200,
                              foregroundColor: _selectedRole == 'parent' ? Colors.white : AppColors.textLight,
                              elevation: _selectedRole == 'parent' ? 2 : 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: _selectedRole == 'child' ? t('child_firstname_label') : t('parent_name_label'),
                        prefixIcon: const Icon(Icons.face_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return _selectedRole == 'child' ? t('child_firstname_label') : t('parent_name_label');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    AvatarSelector(
                      selectedAvatarUrl: _selectedAvatarUrl,
                      onAvatarSelected: (url) {
                        setState(() {
                          _selectedAvatarUrl = url;
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    
                    authProvider.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: () => _submit(t),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.parentPrimary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(
                              _selectedRole == 'child' ? t('register_child_btn') : t('register_parent_btn'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 28),
            
            // Registered kids list
            Text(
              t('active_kids_accounts'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
            const SizedBox(height: 12),
            
            authProvider.children.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Text(t('no_kids_msg'), style: const TextStyle(color: AppColors.textLight)),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: authProvider.children.length,
                    itemBuilder: (context, index) {
                      final kid = authProvider.children[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: Row(
                          children: [
                            AvatarWidget(
                              avatarUrl: kid.avatarUrl,
                              radius: 26,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    kid.displayName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "${t('score_label')}: ${kid.points} Pts",
                                    style: const TextStyle(
                                      color: AppColors.childPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (kid.loginCode != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      "🔑 ${kid.loginCode}",
                                      style: TextStyle(
                                        color: Colors.purple.shade700,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.person_pin_rounded, color: AppColors.childPrimary, size: 22),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => MemberProfileScreen(member: kid)),
                                    );
                                  },
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: "Zobraziť 3D Profil",
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.parentPrimary, size: 22),
                                  onPressed: () => _showMemberQrDialog(context, kid),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: "Zobraziť QR kód",
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Colors.blueGrey, size: 20),
                                  onPressed: () => _editChild(context, kid, t),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: t('edit_btn'),
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                  onPressed: () => _deleteChild(context, kid, t),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  tooltip: t('delete_btn'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  void _editChild(BuildContext context, UserEntity kid, String Function(String) t) {
    final nameController = TextEditingController(text: kid.displayName);
    final pinController = TextEditingController(text: kid.passwordHash ?? kid.loginCode ?? '1111');
    String selectedAvatarUrl = kid.avatarUrl ?? '';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(t('edit_child_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: t('child_firstname_label'),
                          prefixIcon: const Icon(Icons.face_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return t('child_firstname_label');
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: pinController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Osobný PIN / Heslo (napr. 1111)",
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AvatarSelector(
                        selectedAvatarUrl: selectedAvatarUrl,
                        onAvatarSelected: (url) {
                          setState(() {
                            selectedAvatarUrl = url;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(t('cancel_btn')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      Navigator.of(dialogContext).pop();
                      
                      await authProvider.updateChildProfile(
                        kid.uid,
                        nameController.text.trim(),
                        selectedAvatarUrl,
                        pin: pinController.text.trim(),
                      );
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(t('child_updated_success')),
                            backgroundColor: AppColors.approved,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.parentPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(t('save_btn')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editParent(BuildContext context, UserEntity parent, String Function(String) t) {
    final nameController = TextEditingController(text: parent.displayName);
    final pinController = TextEditingController(text: parent.passwordHash ?? parent.loginCode ?? '0000');
    String selectedAvatarUrl = parent.avatarUrl ?? '';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(t('edit_parent_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: t('parent_name_label'),
                          prefixIcon: const Icon(Icons.face_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return t('parent_name_label');
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: pinController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Osobný PIN / Heslo Rodiča (napr. 0000)",
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AvatarSelector(
                        selectedAvatarUrl: selectedAvatarUrl,
                        onAvatarSelected: (url) {
                          setState(() {
                            selectedAvatarUrl = url;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(t('cancel_btn'), style: const TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      Navigator.of(dialogContext).pop();
                      
                      await authProvider.updateChildProfile(
                        parent.uid,
                        nameController.text.trim(),
                        selectedAvatarUrl,
                        pin: pinController.text.trim(),
                      );
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(t('parent_updated_success')),
                            backgroundColor: AppColors.approved,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.parentPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(t('save_btn')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _deleteChild(BuildContext context, UserEntity kid, String Function(String) t) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.warning_rounded, color: Colors.redAccent),
              const SizedBox(width: 8),
              Text(t('delete_child_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(t('delete_child_confirm')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t('cancel_btn')),
            ),
            ElevatedButton(
              onPressed: () async {
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                Navigator.of(dialogContext).pop();
                
                await authProvider.deleteChild(kid.uid);
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t('child_deleted_success')),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t('delete_btn')),
            ),
          ],
        );
      },
    );
  }

  void _showMemberQrDialog(BuildContext context, UserEntity member) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final qrData = "${authProvider.familyCode}:${member.loginCode}";
        final langProvider = Provider.of<LanguageProvider>(context, listen: false);
        final isSk = langProvider.languageCode == 'sk';

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Column(
            children: [
              AvatarWidget(avatarUrl: member.avatarUrl, radius: 24),
              const SizedBox(height: 8),
              Text(
                member.displayName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                isSk ? "Prihlásenie cez QR kód" : "QR Code Login",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                  ],
                ),
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 200.0,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isSk 
                    ? "Naskenuj tento kód v aplikácii pre rýchle prihlásenie."
                    : "Scan this code in the app for instant login.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              Text(
                "${isSk ? 'Kód rodiny' : 'Family code'}: ${authProvider.familyCode}\n${isSk ? 'Osobný kód' : 'Personal code'}: ${member.loginCode}",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                isSk ? "Zavrieť" : "Close",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }
}
