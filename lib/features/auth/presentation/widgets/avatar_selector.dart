import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/utils/avatar_helper.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/custom_avatar_helper.dart';
import '../../../child/presentation/screens/avatar_creator_screen.dart';
import 'avatar_widget.dart';

class AvatarSelector extends StatefulWidget {
  final String? selectedAvatarUrl;
  final ValueChanged<String> onAvatarSelected;

  const AvatarSelector({
    super.key,
    required this.selectedAvatarUrl,
    required this.onAvatarSelected,
  });

  @override
  State<AvatarSelector> createState() => _AvatarSelectorState();
}

class _AvatarSelectorState extends State<AvatarSelector> {
  final ImagePicker _picker = ImagePicker();
  bool _isCustomLoading = false;

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _isCustomLoading = true);
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 150,
        maxHeight: 150,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        final bytes = await File(pickedFile.path).readAsBytes();
        final base64String = base64Encode(bytes);
        final dataUri = 'data:image/png;base64,$base64String';
        widget.onAvatarSelected(dataUri);
      }
    } catch (e) {
      debugPrint("Failed to pick avatar image: $e");
    } finally {
      if (mounted) {
        setState(() => _isCustomLoading = false);
      }
    }
  }

  void _showImageSourceOptions(BuildContext context, String Function(String) t) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (dialogContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(dialogContext).padding.bottom + 8),
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded, color: AppColors.parentPrimary),
                  title: Text(t('take_photo_btn')),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: AppColors.parentPrimary),
                  title: Text(t('choose_gallery_btn')),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Provider.of<LanguageProvider>(context).translate;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCustomSelected = widget.selectedAvatarUrl?.startsWith('data:image') ?? false;
    final isCustomModularSelected = widget.selectedAvatarUrl?.startsWith(CustomAvatarHelper.prefix) ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('preset_avatars_label'),
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppColors.textDark),
        ),
        const SizedBox(height: 12),
        
        // Grid/Wrap of avatars
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...presetAvatars.map((seed) {
              final url = getPresetAvatarUrl(seed);
              final isSelected = widget.selectedAvatarUrl == url;

              return GestureDetector(
                onTap: () => widget.onAvatarSelected(url),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? AppColors.childPrimary : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: isSelected
                        ? [BoxShadow(color: AppColors.childPrimary.withOpacity(0.3), blurRadius: 8, spreadRadius: 1)]
                        : null,
                  ),
                  child: AvatarWidget(
                    avatarUrl: url,
                    radius: 26,
                  ),
                ),
              );
            }),
            
            // Custom modular avatar choice
            if (isCustomModularSelected)
              GestureDetector(
                onTap: () {},
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.childPrimary,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.childPrimary.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: AvatarWidget(
                        avatarUrl: widget.selectedAvatarUrl,
                        radius: 26,
                      ),
                    ),
                  ),
                ),
              ),

            // Custom selection button
            GestureDetector(
              onTap: () => _showImageSourceOptions(context, t),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCustomSelected ? AppColors.childPrimary : Colors.grey.shade300,
                    width: isCustomSelected ? 3 : 1.5,
                  ),
                  color: isCustomSelected ? Colors.transparent : Colors.grey.shade50,
                  boxShadow: isCustomSelected
                      ? [BoxShadow(color: AppColors.childPrimary.withOpacity(0.3), blurRadius: 8, spreadRadius: 1)]
                      : null,
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.transparent,
                  backgroundImage: isCustomSelected ? getAvatarImageProvider(widget.selectedAvatarUrl) : null,
                  child: isCustomSelected
                      ? null
                      : (_isCustomLoading
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : const Icon(Icons.add_a_photo_rounded, size: 20, color: AppColors.textLight)),
                ),
              ),
            ),
          ],
        ),
        if (isCustomSelected) ...[
          const SizedBox(height: 8),
          Text(
            t('custom_photo_label'),
            style: const TextStyle(fontSize: 12, color: AppColors.childPrimary, fontWeight: FontWeight.bold),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('avatar_customizer_btn'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => AvatarCreatorScreen(
                    initialToken: widget.selectedAvatarUrl?.startsWith(CustomAvatarHelper.prefix) == true 
                        ? widget.selectedAvatarUrl 
                        : null,
                    onSave: (token) {
                      widget.onAvatarSelected(token);
                    },
                    isCreationMode: true,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.palette_rounded, size: 18),
            label: Text(t('avatar_customizer_btn')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.parentPrimary,
              side: const BorderSide(color: AppColors.parentPrimary, width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
