
import 'package:flutter/material.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';
import '../../../core/widgets/skinsync_bottom_nav.dart';

class ProgressUi {
  // Shared page layout for Progress screens 48–56.
  static Widget page(
      BuildContext context,
      String title,
      String heading,
      String subtitle,
      List<Widget> children,
      ) {
    // Automatically identify the current screen.
    final routeName =
        ModalRoute.of(context)?.settings.name ?? '';

    final screenId =
        int.tryParse(routeName.split('/').last) ?? 48;

    return Scaffold(
      backgroundColor: AppColors.cream,

      // Top navigation
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.forest,
        centerTitle: true,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
          ),
          onPressed: () {
            final navigator = Navigator.of(context);

            if (navigator.canPop()) {
              navigator.pop();
            } else {
              // No previous route: return to Home.
              AppRouter.go(
                context,
                9,
                replace: true,
              );
            }
          },
        ),

        title: Text(
          title,
          style: AppTextStyles.body(16),
        ),
      ),

      // Your original five-tab navigation.
      bottomNavigationBar: SkinSyncBottomNav(
        currentScreenId: screenId,
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                22, 20, 22, 34,
              ),
              children: [
                Text(
                  'SKINSYNC / YOUR SKIN STUDIO',
                  style: AppTextStyles.label(11),
                ),

                const SizedBox(height: 18),

                Text(
                  heading,
                  style: AppTextStyles.display(35),
                ),

                const SizedBox(height: 8),

                Text(
                  subtitle,
                  style: AppTextStyles.muted(14),
                ),

                const SizedBox(height: 22),

                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Section heading
  static Widget section(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 15,
        bottom: 12,
      ),
      child: Text(
        title,
        style: AppTextStyles.title(23),
      ),
    );
  }

  // Spacing
  static Widget gap([double height = 12]) {
    return SizedBox(height: height);
  }

  // Informational message
  static Widget message(String text) {
    return SkinNotice(text);
  }

  // Reusable action button
  static Widget action(
      String text,
      VoidCallback? onTap, {
        bool outlined = false,
        IconData? icon,
      }) {
    return SkinButton(
      text,
      onTap: onTap,
      outlined: outlined,
      icon: icon,
    );
  }

  // Reusable navigation tile
  static Widget tile(
      String title,
      String subtitle,
      IconData icon,
      VoidCallback onTap,
      ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 12,
      ),
      child: SkinItem(
        title: title,
        detail: subtitle,
        icon: icon,
        onTap: onTap,
      ),
    );
  }

  // Empty state
  static Widget empty(
      String title,
      String subtitle,
      IconData icon,
      ) {
    return SkinCard(
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.sage,
            size: 34,
          ),

          gap(),

          Text(
            title,
            style: AppTextStyles.title(22),
            textAlign: TextAlign.center,
          ),

          gap(6),

          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.muted(13),
          ),
        ],
      ),
    );
  }

  // Display errors
  static Future<void> showError(
      BuildContext context,
      Object error,
      ) async {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error.toString().replaceFirst(
            'Exception: ',
            '',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Navigate using existing numbered routes
  static void go(
      BuildContext context,
      int id,
      ) {
    Navigator.pushNamed(
      context,
      '/screen/$id',
    );
  }

  // Format dates
  static String displayDate(Object? input) {
    final date = DateTime.tryParse(
      input?.toString() ?? '',
    );

    if (date == null) {
      return 'Date unavailable';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }
}
