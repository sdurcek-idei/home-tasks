import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/utils/custom_avatar_helper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class AvatarCreatorScreen extends StatefulWidget {
  final String? initialToken;
  final ValueChanged<String>? onSave;
  final bool isCreationMode;

  const AvatarCreatorScreen({
    super.key,
    this.initialToken,
    this.onSave,
    this.isCreationMode = false,
  });

  @override
  State<AvatarCreatorScreen> createState() => _AvatarCreatorScreenState();
}

class _AvatarCreatorScreenState extends State<AvatarCreatorScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // Current preview configuration state
  String _selectedBg = 'bg_b6e3f4';
  String _selectedSkin = 'skin_f2d3b1';
  String _selectedHair = 'hair_short01';
  String _selectedHairColor = 'hcolor_0e0e0e';
  String _selectedEyes = 'eyes_variant01';
  String _selectedEyebrows = 'eyebrows_variant01';
  String _selectedMouth = 'mouth_variant01';
  String _selectedAcc = 'acc_none';

  final List<String> _categories = [
    'background',
    'skin',
    'hair',
    'hairColor',
    'eyes',
    'eyebrows',
    'mouth',
    'accessory',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    
    // Initialize from initialToken or user's current avatar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      String? token = widget.initialToken;
      if (token == null || !CustomAvatarHelper.isCustomAvatar(token)) {
        final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
        if (user != null && CustomAvatarHelper.isCustomAvatar(user.avatarUrl)) {
          token = user.avatarUrl;
        }
      }
      
      if (token != null && CustomAvatarHelper.isCustomAvatar(token)) {
        final content = token.substring(CustomAvatarHelper.prefix.length);
        final parts = content.split('|');
        setState(() {
          for (var part in parts) {
            if (part.startsWith('bg_')) _selectedBg = part;
            else if (part.startsWith('skin_')) _selectedSkin = part;
            else if (part.startsWith('hair_')) _selectedHair = part;
            else if (part.startsWith('hcolor_')) _selectedHairColor = part;
            else if (part.startsWith('eyes_')) _selectedEyes = part;
            else if (part.startsWith('eyebrows_')) _selectedEyebrows = part;
            else if (part.startsWith('mouth_')) _selectedMouth = part;
            else if (part.startsWith('acc_')) _selectedAcc = part;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _getCurrentToken() {
    return '${CustomAvatarHelper.prefix}$_selectedBg|$_selectedSkin|$_selectedHair|$_selectedHairColor|$_selectedEyes|$_selectedEyebrows|$_selectedMouth|$_selectedAcc';
  }

  String _getModifiedToken(String category, String itemId) {
    String bg = _selectedBg;
    String skin = _selectedSkin;
    String hair = _selectedHair;
    String hairColor = _selectedHairColor;
    String eyes = _selectedEyes;
    String eyebrows = _selectedEyebrows;
    String mouth = _selectedMouth;
    String acc = _selectedAcc;

    if (category == 'background') bg = itemId;
    else if (category == 'skin') skin = itemId;
    else if (category == 'hair') hair = itemId;
    else if (category == 'hairColor') hairColor = itemId;
    else if (category == 'eyes') eyes = itemId;
    else if (category == 'eyebrows') eyebrows = itemId;
    else if (category == 'mouth') mouth = itemId;
    else if (category == 'accessory') acc = itemId;

    return '${CustomAvatarHelper.prefix}$bg|$skin|$hair|$hairColor|$eyes|$eyebrows|$mouth|$acc';
  }

  bool _isItemUnlocked(AvatarItem item, List<String> unlockedItems) {
    if (item.isFree) return true;
    return unlockedItems.contains(item.id);
  }

  String _getCategoryTranslationKey(String category) {
    switch (category) {
      case 'background': return 'tab_bg';
      case 'skin': return 'tab_skin';
      case 'hair': return 'tab_hair';
      case 'hairColor': return 'tab_hair_color';
      case 'eyes': return 'tab_eyes';
      case 'eyebrows': return 'tab_eyebrows';
      case 'mouth': return 'tab_mouth';
      case 'accessory': return 'tab_accessories';
      default: return category;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'background': return Icons.color_lens_rounded;
      case 'skin': return Icons.face_rounded;
      case 'hair': return Icons.face_retouching_natural_rounded;
      case 'hairColor': return Icons.palette_rounded;
      case 'eyes': return Icons.remove_red_eye_rounded;
      case 'eyebrows': return Icons.gesture_rounded;
      case 'mouth': return Icons.sentiment_satisfied_alt_rounded;
      case 'accessory': return Icons.auto_awesome_rounded;
      default: return Icons.category_rounded;
    }
  }

  void _onItemTap(AvatarItem item, bool isUnlocked, AuthProvider authProvider, String Function(String) t) {
    setState(() {
      if (item.category == 'background') _selectedBg = item.id;
      else if (item.category == 'skin') _selectedSkin = item.id;
      else if (item.category == 'hair') _selectedHair = item.id;
      else if (item.category == 'hairColor') _selectedHairColor = item.id;
      else if (item.category == 'eyes') _selectedEyes = item.id;
      else if (item.category == 'eyebrows') _selectedEyebrows = item.id;
      else if (item.category == 'mouth') _selectedMouth = item.id;
      else if (item.category == 'accessory') _selectedAcc = item.id;
    });

    if (!isUnlocked) {
      // Trigger prompt bottom sheet or dialog
      _showUnlockDialog(item, authProvider, t);
    }
  }

  void _showUnlockDialog(AvatarItem item, AuthProvider authProvider, String Function(String) t) {
    final childPoints = authProvider.currentUser?.points ?? 0;
    final hasEnoughPoints = childPoints >= item.cost;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.stars_rounded, color: Colors.amber, size: 28),
              const SizedBox(width: 8),
              Text(
                t('tab_accessories'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.nameSk,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
              ),
              const SizedBox(height: 12),
              Text(
                t('unlock_item_confirm').replaceFirst('{points}', item.cost.toString()),
                style: const TextStyle(fontSize: 15, color: AppColors.textDark),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "${t('score_label')}: $childPoints ⭐",
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textLight),
                  ),
                  Text(
                    "-${item.cost} ⭐",
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber, fontSize: 16),
                  ),
                ],
              ),
              if (!hasEnoughPoints) ...[
                const SizedBox(height: 12),
                Text(
                  t('not_enough_points'),
                  style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
                ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // Revert selection if they canceled
                setState(() {
                  _selectedAcc = 'acc_none';
                });
              },
              child: Text(t('cancel_btn'), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            if (hasEnoughPoints)
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                  final success = await authProvider.unlockAvatarItem(item.id, item.cost);
                  if (mounted) {
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(t('unlock_success')),
                          backgroundColor: AppColors.approved,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    } else if (authProvider.errorMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(authProvider.errorMessage!),
                          backgroundColor: Colors.redAccent,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.childPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(t('approve_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final langProvider = Provider.of<LanguageProvider>(context);
    final t = langProvider.translate;
    final child = authProvider.currentUser;
    final isParentEdit = child?.isParent ?? false;
    final unlockedItems = isParentEdit || widget.isCreationMode
        ? CustomAvatarHelper.allItems.map((e) => e.id).toList()
        : (child?.unlockedItems ?? []);
    final childPoints = child?.points ?? 0;

    // Check if the currently previewed accessory is locked and not owned
    final previewedItem = CustomAvatarHelper.allItems.firstWhere(
      (e) => e.id == _selectedAcc,
      orElse: () => CustomAvatarHelper.allItems.firstWhere((e) => e.category == 'accessory' && e.id == 'acc_none'),
    );
    final isPreviewedLocked = !previewedItem.isFree && !unlockedItems.contains(_selectedAcc);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          t('avatar_creator_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.childGradient,
          ),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Live Avatar Preview Header with Point Scoreboard
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.childGradient,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.childPrimary.withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Avatar Preview
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: SvgPicture.network(
                      CustomAvatarHelper.getDicebearSvgUrl(_getCurrentToken()),
                      fit: BoxFit.cover,
                      placeholderBuilder: (context) => const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  ),
                ),
                
                // Point Scoreboard
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.4)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.stars_rounded, color: Colors.amber, size: 40),
                      const SizedBox(height: 6),
                      Text(
                        "$childPoints",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        t('stars_unit'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Category Tabs
          Container(
            color: AppColors.background,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: AppColors.childPrimary,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorWeight: 3,
              labelColor: AppColors.childPrimary,
              unselectedLabelColor: AppColors.textLight,
              tabs: _categories.map((category) {
                return Tab(
                  icon: Icon(_getCategoryIcon(category)),
                  text: t(_getCategoryTranslationKey(category)),
                );
              }).toList(),
            ),
          ),

          // Grid View area for active category
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _categories.map((category) {
                final items = CustomAvatarHelper.getByCategory(category);
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isUnlocked = _isItemUnlocked(item, unlockedItems);
                    
                    // Determine if currently selected
                    bool isSelected = false;
                    if (category == 'background') isSelected = _selectedBg == item.id;
                    else if (category == 'skin') isSelected = _selectedSkin == item.id;
                    else if (category == 'hair') isSelected = _selectedHair == item.id;
                    else if (category == 'hairColor') isSelected = _selectedHairColor == item.id;
                    else if (category == 'eyes') isSelected = _selectedEyes == item.id;
                    else if (category == 'eyebrows') isSelected = _selectedEyebrows == item.id;
                    else if (category == 'mouth') isSelected = _selectedMouth == item.id;
                    else if (category == 'accessory') isSelected = _selectedAcc == item.id;

                    return GestureDetector(
                      onTap: () => _onItemTap(item, isUnlocked, authProvider, t),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected 
                                ? AppColors.childPrimary 
                                : Colors.grey.shade200,
                            width: isSelected ? 3 : 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // SVG Preview
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: ClipOval(
                                child: SvgPicture.network(
                                  CustomAvatarHelper.getDicebearSvgUrl(_getModifiedToken(category, item.id)),
                                  fit: BoxFit.cover,
                                  placeholderBuilder: (context) => const Center(
                                    child: CircularProgressIndicator(color: AppColors.childPrimary),
                                  ),
                                ),
                              ),
                            ),

                            // Lock overlay for locked premium items
                            if (!isUnlocked)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.lock_rounded, color: Colors.white, size: 22),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.amber,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          "${item.cost}⭐",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ),

          // Bottom Action bar
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: isPreviewedLocked
                    ? ElevatedButton(
                        onPressed: () => _onItemTap(previewedItem, false, authProvider, t),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_open_rounded, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              "Odomknúť za ${previewedItem.cost} ⭐",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    : ElevatedButton(
                        onPressed: authProvider.isLoading
                            ? null
                            : () async {
                                final finalToken = _getCurrentToken();
                                if (widget.onSave != null) {
                                  widget.onSave!(finalToken);
                                } else {
                                  await authProvider.updateAvatar(finalToken);
                                }
                                if (mounted) {
                                  if (authProvider.errorMessage != null && widget.onSave == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(authProvider.errorMessage!),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  } else {
                                    Navigator.of(context).pop();
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.childPrimary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: authProvider.isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                                t('save_btn').toUpperCase(),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
