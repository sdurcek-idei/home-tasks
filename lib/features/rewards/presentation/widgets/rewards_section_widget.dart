import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_themes.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/utils/reward_icon_helper.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/reward_entity.dart';
import '../../domain/entities/reward_request_entity.dart';
import '../providers/rewards_provider.dart';

class RewardsSectionWidget extends StatefulWidget {
  final UserEntity currentUser;
  final bool isParent;
  final bool showTopGreetingBar;
  final bool showParentPointsAdminBar;

  const RewardsSectionWidget({
    Key? key,
    required this.currentUser,
    required this.isParent,
    this.showTopGreetingBar = false,
    this.showParentPointsAdminBar = true,
  }) : super(key: key);

  @override
  State<RewardsSectionWidget> createState() => _RewardsSectionWidgetState();
}

class _RewardsSectionWidgetState extends State<RewardsSectionWidget> {
  String _activeTab = 'odmeny'; // 'odmeny' vs 'ziadosti'

  String _get3dAvatarPath(UserEntity user) {
    if (user.avatarUrl != null && user.avatarUrl!.startsWith('assets/')) {
      return user.avatarUrl!;
    }
    final name = user.displayName.toLowerCase();
    if (name.contains('lili')) return 'assets/images/3d_slider/lili_3d.png';
    if (name.contains('julk') || name.contains('juli')) return 'assets/images/3d_slider/julka_3d.png';
    if (name.contains('oliv')) return 'assets/images/3d_slider/olivia_3d.png';
    if (name.contains('stef') || name.contains('štef')) return 'assets/images/3d_slider/stefan_3d.png';
    if (name.contains('mirk') || name.contains('mira')) return 'assets/images/3d_slider/mirka_3d.png';
    return 'assets/images/3d_slider/julka_3d.png';
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final authProvider = context.watch<AuthProvider>();
    final rewardsProvider = context.watch<RewardsProvider>();

    final rewards = rewardsProvider.rewards;
    final requests = rewardsProvider.requests;
    final familyMembers = authProvider.familyMembers;
    final children = familyMembers.where((m) => m.role == 'child').toList();

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 10.0, bottom: 82.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Optional Top Greeting Bar
          if (widget.showTopGreetingBar) ...[
            _buildTopGreetingBar(context, isDark, rewardsProvider),
            const SizedBox(height: 6),
          ],

          // 2. Score Hero Card - Only if showTopGreetingBar is explicitly enabled
          if (!widget.isParent && widget.showTopGreetingBar) ...[
            _buildScoreHeroCard(context, isDark),
            const SizedBox(height: 6),
          ],

          // 3. Children Points Bar ("👨‍👩‍👧 Rodičovská úprava bodov / Body detí")
          if (widget.isParent && widget.showParentPointsAdminBar && children.isNotEmpty) ...[
            _buildParentPointsAdminBar(context, isDark, authProvider, children),
            const SizedBox(height: 6),
          ],

          // 4. Main Sub-Tabs Toggle (Odmeny vs Žiadosti) & Create Reward Header Button
          _buildSubTabsToggleAndHeader(context, isDark, requests.length, rewardsProvider),
          const SizedBox(height: 6),

          // 5. Stack Content (Odmeny vs Žiadosti)
          if (_activeTab == 'odmeny')
            _buildRewardsCatalogStack(context, isDark, rewardsProvider, rewards, authProvider)
          else
            _buildRequestsHistoryStack(context, isDark, rewardsProvider, requests),
        ],
      ),
    );
  }

  // 1. Top Greeting / Action Bar (Optional)
  // 1. Top Greeting / Action Bar (Optional)
  Widget _buildTopGreetingBar(BuildContext context, bool isDark, RewardsProvider rewardsProvider) {
    final name = widget.currentUser.displayName.isNotEmpty ? widget.currentUser.displayName : 'Používateľ';
    final avatarAsset = _get3dAvatarPath(widget.currentUser);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? Colors.white30 : Colors.black12,
                    width: 2,
                  ),
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                ),
                child: ClipOval(
                  child: Image.asset(
                    avatarAsset,
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.amber),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ahoj, $name! 👋',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        if (widget.isParent) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: () => showCreateRewardModal(context, rewardsProvider),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: AppColors.getThemeGradientByIndex(
                  widget.currentUser.themeIndex,
                  displayName: widget.currentUser.displayName,
                  avatarUrl: widget.currentUser.avatarUrl,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.getThemeColorByIndex(
                      widget.currentUser.themeIndex,
                      displayName: widget.currentUser.displayName,
                      avatarUrl: widget.currentUser.avatarUrl,
                    ).withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Text("🎁", style: TextStyle(fontSize: 12)),
                  SizedBox(width: 4),
                  Text(
                    "Priradiť odmenu",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // 2. Score Hero Card (Purple / Pink gradient card with star badge)
  Widget _buildScoreHeroCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8B5CF6).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.25), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MOJE CELKOVÉ SKÓRE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${widget.currentUser.points}',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'hviezd',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.22),
              border: Border.all(color: Colors.white.withOpacity(0.4), width: 1),
            ),
            child: const Center(
              child: Text(
                '⭐',
                style: TextStyle(fontSize: 26),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. Parent Points Admin Bar ("👨‍👩‍👧 Rodičovská úprava bodov")
  Widget _buildParentPointsAdminBar(
    BuildContext context,
    bool isDark,
    AuthProvider authProvider,
    List<UserEntity> children,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
          width: 1,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '👨‍👩‍👧 Úprava bodov detí',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white.withOpacity(0.95) : const Color(0xFF0F172A),
                ),
              ),
              Text(
                'Tap pre +/- bodov',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 58,
            child: Builder(
              builder: (context) {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                final visibleChildren = children.where((c) => !auth.isChildBaby(c.uid)).toList();
                return ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: visibleChildren.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final child = visibleChildren[index];
                final isSelf = child.uid == widget.currentUser.uid;
                final avatar = _get3dAvatarPath(child);

                // Derive theme / profile colors for each child bubble
                final nameLower = child.displayName.toLowerCase();
                Color bubbleBg;
                Color bubbleBorder;

                if (child.activeThemeId != 'default') {
                  final theme = AppThemes.getThemeById(child.activeThemeId);
                  bubbleBg = isDark ? theme.primaryColor.withOpacity(0.22) : theme.primaryColor.withOpacity(0.12);
                  bubbleBorder = isDark ? theme.primaryColor.withOpacity(0.45) : theme.primaryColor.withOpacity(0.35);
                } else if (nameLower.contains('lili')) {
                  bubbleBg = isDark ? const Color(0xFFEC407A).withOpacity(0.2) : const Color(0xFFFCE7F3);
                  bubbleBorder = isDark ? const Color(0xFFEC407A).withOpacity(0.45) : const Color(0xFFF472B6);
                } else if (nameLower.contains('julk') || nameLower.contains('juli')) {
                  bubbleBg = isDark ? const Color(0xFFF97316).withOpacity(0.2) : const Color(0xFFFFEDD5);
                  bubbleBorder = isDark ? const Color(0xFFF97316).withOpacity(0.45) : const Color(0xFFFB923C);
                } else if (nameLower.contains('oliv')) {
                  bubbleBg = isDark ? const Color(0xFF0284C7).withOpacity(0.2) : const Color(0xFFE0F2FE);
                  bubbleBorder = isDark ? const Color(0xFF0284C7).withOpacity(0.45) : const Color(0xFF38BDF8);
                } else if (nameLower.contains('stef') || nameLower.contains('štef')) {
                  bubbleBg = isDark ? const Color(0xFF10B981).withOpacity(0.2) : const Color(0xFFD1FAE5);
                  bubbleBorder = isDark ? const Color(0xFF10B981).withOpacity(0.45) : const Color(0xFF34D399);
                } else {
                  bubbleBg = isDark ? const Color(0xFF8B5CF6).withOpacity(0.2) : const Color(0xFFF3E8FF);
                  bubbleBorder = isDark ? const Color(0xFF8B5CF6).withOpacity(0.45) : const Color(0xFFA78BFA);
                }

                return Container(
                  constraints: const BoxConstraints(minWidth: 170, maxWidth: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: bubbleBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: bubbleBorder,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      ClipOval(
                        child: Image.asset(
                          avatar,
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.face, size: 26, color: Colors.amber),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isSelf ? '${child.displayName} (Ja)' : child.displayName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${child.points} Pts',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isParent) ...[
                        const SizedBox(width: 6),
                        // Controls (+ / -)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () => _adjustPoints(context, authProvider, child, 10),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(Icons.add, color: Colors.white, size: 16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => _adjustPoints(context, authProvider, child, -10),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(Icons.remove, color: Colors.white, size: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _adjustPoints(BuildContext context, AuthProvider authProvider, UserEntity child, int delta) async {
    try {
      await authProvider.adjustChildPoints(
        child.uid,
        delta,
        delta >= 0 ? "Úprava od rodiča" : "Odpočítanie bodov",
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Body pre ${child.displayName} boli upravené (${delta >= 0 ? "+$delta" : "$delta"} pts)'),
          backgroundColor: delta >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chyba pri úprave bodov: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // 4. Main Sub-Tabs Toggle (Odmeny vs Žiadosti) & Create Reward Header Button
  Widget _buildSubTabsToggleAndHeader(
    BuildContext context,
    bool isDark,
    int requestsCount,
    RewardsProvider rewardsProvider,
  ) {
    final isTabOdmeny = _activeTab == 'odmeny';

    final userGradient = AppColors.getThemeGradientByIndex(
      widget.currentUser.themeIndex,
      displayName: widget.currentUser.displayName,
      avatarUrl: widget.currentUser.avatarUrl,
    );
    final userColor = AppColors.getThemeColorByIndex(
      widget.currentUser.themeIndex,
      displayName: widget.currentUser.displayName,
      avatarUrl: widget.currentUser.avatarUrl,
    );

    return Column(
      children: [
        if (widget.isParent && !widget.showTopGreetingBar) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🎁 Katalóg odmien',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              InkWell(
                onTap: () => showCreateRewardModal(context, rewardsProvider),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: userGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: userColor.withOpacity(0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🎁', style: TextStyle(fontSize: 13)),
                      SizedBox(width: 6),
                      Text(
                        'Pridať odmenu',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              // Tab 1: Odmeny za body
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _activeTab = 'odmeny'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: isTabOdmeny ? userGradient : null,
                      borderRadius: BorderRadius.circular(19),
                      boxShadow: isTabOdmeny
                          ? [
                              BoxShadow(
                                color: userColor.withOpacity(0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        '🎁 Odmeny za body',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: isTabOdmeny
                              ? Colors.white
                              : (isDark ? Colors.white70 : const Color(0xFF475569)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Tab 2: Žiadosti a história
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _activeTab = 'ziadosti'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: !isTabOdmeny ? userGradient : null,
                      borderRadius: BorderRadius.circular(19),
                      boxShadow: !isTabOdmeny
                          ? [
                              BoxShadow(
                                color: userColor.withOpacity(0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : [],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '⏱️ Žiadosti',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: !isTabOdmeny
                                ? Colors.white
                                : (isDark ? Colors.white70 : const Color(0xFF475569)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$requestsCount',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: !isTabOdmeny ? Colors.white : (isDark ? Colors.white : Colors.black87),
                            ),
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
      ],
    );
  }

  // 5A. Rewards Catalog Stack
  Widget _buildRewardsCatalogStack(
    BuildContext context,
    bool isDark,
    RewardsProvider rewardsProvider,
    List<RewardEntity> rewards,
    AuthProvider authProvider,
  ) {
    if (rewards.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
          ),
        ),
        child: Column(
          children: [
            const Text('🎁', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text(
              'Zatiaľ nie sú vytvorené žiadne odmeny.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
            ),
            if (widget.isParent) ...[
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () => showCreateRewardModal(context, rewardsProvider),
                icon: const Text('🎁'),
                label: const Text('Pridať prvú odmenu', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.getThemeColorByIndex(
                    widget.currentUser.themeIndex,
                    displayName: widget.currentUser.displayName,
                    avatarUrl: widget.currentUser.avatarUrl,
                  ),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rewards.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = rewards[index];
        return _buildRewardCard(context, isDark, rewardsProvider, item, authProvider);
      },
    );
  }

  // Single Reward Card Widget
  Widget _buildRewardCard(
    BuildContext context,
    bool isDark,
    RewardsProvider rewardsProvider,
    RewardEntity item,
    AuthProvider authProvider,
  ) {
    final userPoints = widget.currentUser.points;
    final canAfford = userPoints >= item.pointsRequired;

    // Calculate total contributions for shared rewards
    int totalContributed = 0;
    if (item.isShared && item.contributions.isNotEmpty) {
      totalContributed = item.contributions.values.fold(0, (sum, val) => sum + val);
    }
    final int pct = item.pointsRequired > 0
        ? ((totalContributed / item.pointsRequired) * 100).clamp(0, 100).round()
        : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF10B981).withOpacity(0.12) : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF10B981).withOpacity(0.3) : const Color(0xFFA7F3D0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 3D Icon Circle Container
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade100,
                  border: Border.all(
                    color: isDark ? Colors.white.withOpacity(0.2) : Colors.grey.shade300,
                  ),
                ),
                child: RewardIconHelper.buildModernRewardIconBadge(
                  item.iconKey,
                  title: item.title,
                  size: 52,
                  iconSize: 26,
                ),
              ),
              const SizedBox(width: 12),

              // Title & Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Price Pill (Amber)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.35)),
                ),
                child: Text(
                  '${item.pointsRequired} 🌟',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),

          // If Shared Reward: Linear Progress Bar Track
          if (item.isShared) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.04) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.group, size: 13, color: Color(0xFF3B82F6)),
                      SizedBox(width: 4),
                      Text(
                        '👥 Spoločná odmena rodiny',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (pct / 100).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: isDark ? Colors.white.withOpacity(0.15) : Colors.grey.shade300,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Vyzbierané: $totalContributed / ${item.pointsRequired} b. ($pct%)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Action Button Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Parent options (Edit / Delete)
              if (widget.isParent)
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blueAccent),
                      tooltip: 'Upraviť odmenu',
                      onPressed: () => showCreateRewardModal(context, rewardsProvider, rewardToEdit: item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                      tooltip: 'Zmazať odmenu',
                      onPressed: () => _confirmDeleteReward(context, rewardsProvider, item),
                    ),
                  ],
                )
              else
                const SizedBox(),

              // Primary Action Button for Children: Požiadať / Prispieť / Nedostatok
              if (!widget.isParent) ...[
                Builder(builder: (_) {
                  final userColor = AppColors.getThemeColorByIndex(
                    widget.currentUser.themeIndex,
                    displayName: widget.currentUser.displayName,
                    avatarUrl: widget.currentUser.avatarUrl,
                  );
                  if (item.isShared) {
                    return ElevatedButton.icon(
                      onPressed: () => _showContributeDialog(context, rewardsProvider, item),
                      icon: const Text('🤝', style: TextStyle(fontSize: 13)),
                      label: const Text(
                        'Prispieť bodmi',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        backgroundColor: userColor,
                        elevation: 3,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    );
                  } else if (canAfford) {
                    return ElevatedButton.icon(
                      onPressed: () => _requestReward(context, rewardsProvider, item),
                      icon: const Text('🎁', style: TextStyle(fontSize: 13)),
                      label: const Text(
                        'Požiadať o odmenu',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        backgroundColor: userColor,
                        elevation: 3,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    );
                  } else {
                    return ElevatedButton.icon(
                      onPressed: null,
                      icon: const Text('🔒', style: TextStyle(fontSize: 13)),
                      label: const Text(
                        'Nedostatok bodov',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        disabledBackgroundColor: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade300,
                        disabledForegroundColor: isDark ? Colors.white38 : Colors.grey.shade600,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    );
                  }
                }),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // 5B. Requests & History Stack
  Widget _buildRequestsHistoryStack(
    BuildContext context,
    bool isDark,
    RewardsProvider rewardsProvider,
    List<RewardRequestEntity> requests,
  ) {
    if (requests.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade300,
          ),
        ),
        child: Column(
          children: [
            const Text('🎁', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text(
              'Žiadne aktívne žiadosti o odmenu.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final req = requests[index];
        final dateStr = '${req.requestedAt.day}.${req.requestedAt.month}.${req.requestedAt.year}';

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFFF97316).withOpacity(0.12) : const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? const Color(0xFFF97316).withOpacity(0.3) : const Color(0xFFFDBA74),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.rewardTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${req.childName} • ${req.points} b. • $dateStr',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                    if (req.rejectionReason != null && req.rejectionReason!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Dôvod zamietnutia: ${req.rejectionReason}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Status Badge or Parent Action Buttons
              if (req.status == 'approved')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.35)),
                  ),
                  child: const Text(
                    '✅ Schválené',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                  ),
                )
              else if (req.status == 'rejected')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.35)),
                  ),
                  child: const Text(
                    '❌ Zamietnuté',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFDC2626)),
                  ),
                )
              else if (widget.isParent)
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () => _approveRequest(context, rewardsProvider, req),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        backgroundColor: const Color(0xFF10B981),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Schváliť', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton(
                      onPressed: () => _showRejectDialog(context, rewardsProvider, req),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        backgroundColor: const Color(0xFFEF4444),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Zamietnuť', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.35)),
                  ),
                  child: const Text(
                    '⏳ Čaká na schválenie',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFD97706)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // Action Helpers
  Future<void> _requestReward(BuildContext context, RewardsProvider rewardsProvider, RewardEntity item) async {
    try {
      await rewardsProvider.requestReward(
        item.id,
        item.title,
        widget.currentUser.uid,
        widget.currentUser.displayName,
        item.pointsRequired,
        familyId: widget.currentUser.familyId,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🎁 Žiadosť o odmenu "${item.title}" bola odoslaná rodičovi!'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chyba: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _showContributeDialog(BuildContext context, RewardsProvider rewardsProvider, RewardEntity item) async {
    final controller = TextEditingController(text: '25');
    final isDark = context.read<ThemeProvider>().isDarkMode;
    final userColor = AppColors.getThemeColorByIndex(
      widget.currentUser.themeIndex,
      displayName: widget.currentUser.displayName,
      avatarUrl: widget.currentUser.avatarUrl,
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF161A26) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '🤝 Prispieť na odmenu "${item.title}"',
          style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Zadajte počet bodov, ktorými chcete prispieť (máš ${widget.currentUser.points} b.):',
              style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF475569)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                suffixText: 'pts',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Zrušiť', style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: userColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final pts = int.tryParse(controller.text) ?? 0;
              if (pts <= 0) return;
              if (pts > widget.currentUser.points) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nemáš dostatok bodov!'), backgroundColor: Colors.red),
                );
                return;
              }
              Navigator.pop(ctx);
              await rewardsProvider.contributeToReward(
                item.id,
                widget.currentUser.uid,
                widget.currentUser.displayName,
                pts,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🤝 Prispel/a si $pts bodmi na odmenu "${item.title}"!'),
                  backgroundColor: const Color(0xFF10B981),
                ),
              );
            },
            child: const Text('Prispieť', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _approveRequest(BuildContext context, RewardsProvider rewardsProvider, RewardRequestEntity req) async {
    try {
      await rewardsProvider.approveRewardRequest(req.id, req.childId, req.points);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Žiadosť pre "${req.rewardTitle}" bola schválená!'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chyba: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _showRejectDialog(BuildContext context, RewardsProvider rewardsProvider, RewardRequestEntity req) async {
    final controller = TextEditingController(text: 'Nedostatok splnených úloh');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('❌ Zamietnuť žiadosť'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Zadajte dôvod zamietnutia odmeny:'),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Zrušiť'),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = controller.text.trim();
              Navigator.pop(ctx);
              await rewardsProvider.rejectRewardRequest(req.id, reason.isNotEmpty ? reason : 'Stornované rodičom');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('❌ Žiadosť bola zamietnutá.'), backgroundColor: Colors.orange),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Zamietnuť', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteReward(BuildContext context, RewardsProvider rewardsProvider, RewardEntity item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Zmazať odmenu?'),
        content: Text('Naozaj chcete zmazať odmenu "${item.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Zrušiť')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Zmazať', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await rewardsProvider.deleteReward(item.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Odmena "${item.title}" bola zmazaná.')),
      );
    }
  }
}

// Global Static Function to Open Create/Edit Reward Modal from anywhere
void showCreateRewardModal(
  BuildContext context,
  RewardsProvider rewardsProvider, {
  RewardEntity? rewardToEdit,
}) {
  final titleController = TextEditingController(text: rewardToEdit?.title ?? '');
  final descController = TextEditingController(text: rewardToEdit?.description ?? '');
  final priceController = TextEditingController(text: rewardToEdit?.pointsRequired.toString() ?? '50');
  bool isShared = rewardToEdit?.isShared ?? false;
  String selectedIconKey = rewardToEdit?.iconKey ?? 'ice_cream';

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) {
        final isDark = context.watch<ThemeProvider>().isDarkMode;
        final authProvider = context.watch<AuthProvider>();
        final currentUser = authProvider.currentUser;

        final bottomInsets = MediaQuery.of(context).viewInsets.bottom;
        final bottomPadding = MediaQuery.of(context).padding.bottom;
        final extraBottomPadding = bottomInsets > 0 ? bottomInsets + 20.0 : (bottomPadding > 0 ? bottomPadding + 28.0 : 36.0);

        return Container(
          padding: EdgeInsets.only(
            bottom: extraBottomPadding,
            top: 24,
            left: 24,
            right: 24,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF151828) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.2) : Colors.grey.shade300,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🎁', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 8),
                    Text(
                      rewardToEdit != null ? 'Upraviť odmenu' : 'Priraď novú odmenu',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Icon Selector
                Text(
                  'IKONA ODMENY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white.withOpacity(0.8) : Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: RewardIconHelper.inferIconKey(selectedIconKey, titleController.text),
                  dropdownColor: isDark ? const Color(0xFF1E2238) : Colors.white,
                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'ice_cream', child: Text('🍦 3D Zmrzlina')),
                    DropdownMenuItem(value: 'gaming', child: Text('🎮 3D Tablet / Xbox Hranie')),
                    DropdownMenuItem(value: 'movie', child: Text('🎬 3D Pozeranie Rozprávky')),
                    DropdownMenuItem(value: 'toy', child: Text('🧸 3D Nová Hračka')),
                    DropdownMenuItem(value: 'bike', child: Text('🚲 Bicykel / Výlet')),
                    DropdownMenuItem(value: 'park', child: Text('🎡 Zábavný park')),
                    DropdownMenuItem(value: 'default', child: Text('⭐ Všeobecná odmena')),
                  ],
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedIconKey = val);
                  },
                ),
                const SizedBox(height: 14),

                // Title
                Text(
                  'NÁZOV ODMENY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white.withOpacity(0.8) : Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: titleController,
                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    hintText: 'Napr. Výlet do akvaparku...',
                    hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Description
                Text(
                  'POPIS ODMENY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white.withOpacity(0.8) : Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: descController,
                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    hintText: 'Podrobnosti odmeny...',
                    hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Points Price
                Text(
                  'CENA V BODOCH',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white.withOpacity(0.8) : Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    hintText: 'Napr. 50',
                    hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Shared Checkbox Switch
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Spoločná odmena (pre viac detí)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    Switch(
                      value: isShared,
                      activeColor: AppColors.getThemeColorByIndex(
                        currentUser?.themeIndex,
                        displayName: currentUser?.displayName,
                        avatarUrl: currentUser?.avatarUrl,
                      ),
                      onChanged: (val) => setModalState(() => isShared = val),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        'Zrušiť',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () async {
                        final title = titleController.text.trim();
                        final desc = descController.text.trim();
                        final pts = int.tryParse(priceController.text) ?? 50;

                        if (title.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Prosím zadajte názov odmeny!'), backgroundColor: Colors.orange),
                          );
                          return;
                        }

                        final parentId = currentUser?.uid ?? '';
                        final familyId = currentUser?.familyId ?? parentId;

                        Navigator.pop(ctx);
                        if (rewardToEdit != null) {
                          await rewardsProvider.updateReward(
                            rewardToEdit.id,
                            title,
                            desc,
                            pts,
                            parentId,
                            isShared: isShared,
                            familyId: familyId,
                            contributions: rewardToEdit.contributions,
                            iconKey: selectedIconKey,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('🎉 Odmena "$title" bola upravená!'),
                              backgroundColor: const Color(0xFF10B981),
                            ),
                          );
                        } else {
                          await rewardsProvider.createReward(
                            title,
                            desc,
                            pts,
                            parentId,
                            isShared: isShared,
                            familyId: familyId,
                            iconKey: selectedIconKey,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('🎉 Nová odmena "$title" bola dodaná do katalógu!'),
                              backgroundColor: const Color(0xFF10B981),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        backgroundColor: AppColors.getThemeColorByIndex(
                          currentUser?.themeIndex,
                          displayName: currentUser?.displayName,
                          avatarUrl: currentUser?.avatarUrl,
                        ),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text(
                        '💾 Uložiť odmenu',
                        style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    ),
  );
}
