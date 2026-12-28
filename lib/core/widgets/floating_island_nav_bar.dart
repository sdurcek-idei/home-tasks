import 'dart:ui';
import 'package:flutter/material.dart';

class FloatingNavItem {
  final IconData icon;
  final String label;

  const FloatingNavItem({
    required this.icon,
    required this.label,
  });
}

class FloatingIslandNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<FloatingNavItem> items;
  final bool isDark;
  final Gradient? activePillGradient;

  const FloatingIslandNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.isDark = false,
    this.activePillGradient,
  });

  @override
  State<FloatingIslandNavBar> createState() => _FloatingIslandNavBarState();
}

class _FloatingIslandNavBarState extends State<FloatingIslandNavBar> {
  late int _activeIndex;

  @override
  void initState() {
    super.initState();
    _activeIndex = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant FloatingIslandNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex && widget.currentIndex != _activeIndex) {
      setState(() {
        _activeIndex = widget.currentIndex;
      });
    }
  }

  void _handleTap(int index) {
    if (index == _activeIndex) return;
    setState(() {
      _activeIndex = index;
    });

    // Pre-slide delay (~180ms) so user sees the pill slide before page section updates
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) {
        widget.onTap(index);
      }
    });
  }

  Widget _buildNavItem(int index, FloatingNavItem item, double itemWidth) {
    final isSelected = index == _activeIndex;

    return GestureDetector(
      onTap: () => _handleTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: itemWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              transform: isSelected
                  ? (Matrix4.identity()..translate(0.0, -2.0)..scale(1.18))
                  : Matrix4.identity(),
              transformAlignment: Alignment.center,
              child: Icon(
                item.icon,
                size: 22,
                color: isSelected
                    ? Colors.white
                    : (widget.isDark ? Colors.white60 : const Color(0xFF64748B)),
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                color: isSelected
                    ? Colors.white
                    : (widget.isDark ? Colors.white70 : const Color(0xFF64748B)),
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12.0, left: 16.0, right: 16.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                  child: Container(
                    height: 66,
                    decoration: BoxDecoration(
                      color: widget.isDark
                          ? const Color(0xFF1E293B).withOpacity(0.85)
                          : Colors.white.withOpacity(0.88),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: widget.isDark
                            ? Colors.white.withOpacity(0.18)
                            : Colors.white.withOpacity(0.6),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.isDark
                              ? Colors.black.withOpacity(0.45)
                              : const Color(0xFF0F172A).withOpacity(0.15),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final totalWidth = constraints.maxWidth;
                        const horizontalPadding = 8.0;
                        final contentWidth = totalWidth - (horizontalPadding * 2);
                        final itemWidth = contentWidth / widget.items.length;

                        return Stack(
                          children: [
                            // Sliding active pill (.nav-active-pill) with cubic-bezier spring physics
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 400),
                              curve: const Cubic(0.34, 1.56, 0.64, 1.0),
                              left: horizontalPadding + (_activeIndex * itemWidth),
                              top: 6.0,
                              bottom: 6.0,
                              width: itemWidth,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: widget.activePillGradient ??
                                      const LinearGradient(
                                        colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (widget.activePillGradient is LinearGradient
                                              ? (widget.activePillGradient as LinearGradient).colors.first
                                              : const Color(0xFFF97316))
                                          .withOpacity(0.42),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.35),
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                            // Nav items row
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: List.generate(
                                  widget.items.length,
                                  (index) => _buildNavItem(index, widget.items[index], itemWidth),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
}
