
import 'package:flutter/material.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class EducationScaffold extends StatelessWidget {
  const EducationScaffold({
    super.key,
    required this.pageTitle,
    required this.children,
    this.onRefresh,
  });

  final String pageTitle;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        24, 22, 24, 38,
      ),
      children: children,
    );

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        centerTitle: true,
        title: Text(pageTitle),
      ),
      bottomNavigationBar: const EducationBottomNav(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
            const BoxConstraints(maxWidth: 520),
            child: onRefresh == null
                ? list
                : RefreshIndicator(
              color: AppColors.forest,
              onRefresh: onRefresh!,
              child: list,
            ),
          ),
        ),
      ),
    );
  }
}

class EducationBottomNav extends StatelessWidget {
  const EducationBottomNav({super.key});

  @override
  Widget build(BuildContext context) {
    const items = <(IconData, String, int)>[
      (Icons.home_outlined, 'Home', 9),
      (Icons.center_focus_strong, 'Analyze', 16),
      (Icons.spa_outlined, 'Routine', 26),
      (Icons.local_mall_outlined, 'Products', 34),
      (Icons.person_outline, 'Profile', 10),
    ];

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          4, 5, 4, 4,
        ),
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(
            top: BorderSide(color: AppColors.sand),
          ),
        ),
        child: Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceAround,
          children: items.map((item) {
            return InkWell(
              onTap: () => AppRouter.go(
                context,
                item.$3,
                replace: true,
              ),
              child: SizedBox(
                width: 67,
                height: 55,
                child: Column(
                  mainAxisAlignment:
                  MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.$1,
                      size: 22,
                      color: AppColors.plum,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.$2,
                      style: AppTextStyles.label(10)
                          .copyWith(
                        color: AppColors.forest,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class EducationHeader extends StatelessWidget {
  const EducationHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Text(
          'SKINSYNC / SKINCARE LIBRARY',
          style: AppTextStyles.label(10),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          style: AppTextStyles.display(35),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: AppTextStyles.muted(13),
        ),
        const SizedBox(height: 25),
      ],
    );
  }
}

class EducationArticleTile extends StatelessWidget {
  const EducationArticleTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.icon = Icons.menu_book_outlined,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
      const EdgeInsets.only(bottom: 10),
      child: SkinItem(
        title: title,
        detail: subtitle,
        icon: icon,
        onTap: onTap,
      ),
    );
  }
}

class EducationMessage extends StatelessWidget {
  const EducationMessage({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SkinNotice(message),
        if (onRetry != null) ...[
          const SizedBox(height: 14),
          SkinButton(
            'Try again',
            onTap: onRetry,
          ),
        ],
      ],
    );
  }
}

class EducationLoading extends StatelessWidget {
  const EducationLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.forest,
        ),
      ),
    );
  }
}

Future<void> pushEducationPage(
    BuildContext context,
    Widget page,
    ) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => page,
    ),
  );
}
