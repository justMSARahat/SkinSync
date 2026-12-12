
import 'package:flutter/material.dart';

import '../../app/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class SkinSyncBottomNav extends StatelessWidget {
  const SkinSyncBottomNav({
    super.key,
    required this.currentScreenId,
  });

  final int currentScreenId;

  // Determine which navigation tab should be active.
  int get activeTab {
    if (currentScreenId >= 10 && currentScreenId <= 15) {
      return 10;
    }

    if (currentScreenId >= 16 && currentScreenId <= 25) {
      return 16;
    }

    if (currentScreenId >= 26 && currentScreenId <= 33) {
      return 26;
    }

    if (currentScreenId >= 34 && currentScreenId <= 42) {
      return 34;
    }

    return 9;
  }

  void navigate(BuildContext context, int destination) {
    // Stay on the selected root page.
    if (currentScreenId == destination) return;

    AppRouter.go(
      context,
      destination,
      replace: true,
    );
  }

  Widget navIcon(
    BuildContext context,
    IconData icon,
    String label,
    int destination,
  ) {
    final selected = activeTab == destination;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => navigate(context, destination),
          child: Container(
            height: 55,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.mist
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected
                      ? AppColors.forest
                      : AppColors.plum,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label(10).copyWith(
                    color: selected
                        ? AppColors.forest
                        : AppColors.plum,
                    fontWeight: selected
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 5, 4, 4),
          decoration: const BoxDecoration(
            color: AppColors.paper,
            border: Border(
              top: BorderSide(
                color: AppColors.sand,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              navIcon(
                context,
                Icons.home_outlined,
                'Home',
                9,
              ),
              navIcon(
                context,
                Icons.center_focus_strong,
                'Analyze',
                16,
              ),
              navIcon(
                context,
                Icons.spa_outlined,
                'Routine',
                26,
              ),
              navIcon(
                context,
                Icons.local_mall_outlined,
                'Products',
                34,
              ),
              navIcon(
                context,
                Icons.person_outline,
                'Profile',
                10,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
