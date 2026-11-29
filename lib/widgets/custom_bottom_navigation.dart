// [Chat #24: "1. the heighlighted bottom bar is missing 2. and it is not looking in squire, looks reactangle 3. need profile tab also"]
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class _NavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  const _NavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
  });
}

class CustomBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  // [Chat #24: Added Profile as 5th tab]
  static const List<_NavItem> _navItems = [
    _NavItem(
      activeIcon: Icons.home_rounded,
      inactiveIcon: Icons.home_outlined,
      label: 'Home',
    ),
    _NavItem(
      activeIcon: Icons.spa_rounded,
      inactiveIcon: Icons.spa_outlined,
      label: 'Services',
    ),
    _NavItem(
      activeIcon: Icons.shopping_bag_rounded,
      inactiveIcon: Icons.shopping_bag_outlined,
      label: 'Products',
    ),
    _NavItem(
      activeIcon: Icons.info_rounded,
      inactiveIcon: Icons.info_outline_rounded,
      label: 'About',
    ),
    _NavItem(
      activeIcon: Icons.person_rounded,
      inactiveIcon: Icons.person_outline_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.transparent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: SizedBox(
            height: 74,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalWidth = constraints.maxWidth;
                final itemCount = _navItems.length;
                final itemWidth = totalWidth > 0 ? totalWidth / itemCount : 0.0;

                // [Chat #24: Calculate square dimensions for active card so it is square, not rectangle]
                final cardWidth = itemWidth > 0 ? math.min(itemWidth - 4, 82.0) : 0.0;
                final cardLeft = (itemWidth > 0 && currentIndex >= 0 && currentIndex < itemCount)
                    ? (currentIndex * itemWidth) + ((itemWidth - cardWidth) / 2)
                    : 0.0;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Floating Base Navigation Bar
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 10,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.textPrimary.withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 2. Sliding Active Square Card with Bottom Highlighted Bar
                    if (itemWidth > 0 && currentIndex >= 0 && currentIndex < itemCount)
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeInOutCubic,
                        left: cardLeft,
                        top: 0,
                        bottom: 0,
                        width: cardWidth,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            // White elevated square card
                            Positioned(
                              top: 0,
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(18), // [Chat #24: Rounded square]
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.textPrimary.withValues(alpha: 0.10),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // [Chat #24: Highlighted bottom orange bar pill]
                            Positioned(
                              bottom: 0,
                              child: Container(
                                width: 34,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 3. Interactive Tab Buttons Row
                    Positioned.fill(
                      child: Row(
                        children: List.generate(itemCount, (index) {
                          final isSelected = currentIndex == index;
                          final item = _navItems[index];

                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onTap(index),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutCubic,
                                padding: EdgeInsets.only(
                                  top: isSelected ? 6 : 16,
                                  bottom: isSelected ? 8 : 2,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedScale(
                                      scale: isSelected ? 1.08 : 1.0,
                                      duration: const Duration(milliseconds: 250),
                                      curve: Curves.easeOutCubic,
                                      child: Icon(
                                        isSelected ? item.activeIcon : item.inactiveIcon,
                                        color: isSelected ? AppColors.primary : AppColors.textMuted,
                                        size: 23,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    AnimatedDefaultTextStyle(
                                      duration: const Duration(milliseconds: 250),
                                      curve: Curves.easeOutCubic,
                                      style: (Theme.of(context).textTheme.bodySmall ?? const TextStyle()).copyWith(
                                        color: isSelected ? AppColors.primary : AppColors.textMuted,
                                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                        fontSize: 11,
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
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
