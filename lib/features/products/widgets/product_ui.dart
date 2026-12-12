
import 'package:flutter/material.dart';

import '../../../app/app_router.dart';
import '../../../core/widgets/skinsync_bottom_nav.dart';

class ProductUi {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  static void go(
      BuildContext context,
      int id, {
        Object? arguments,
      }) {
    Navigator.pushNamed(
      context,
      '/screen/$id',
      arguments: arguments,
    );
  }

  static void error(
      BuildContext context,
      Object value,
      ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value.toString()),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static String text(dynamic value) {
    return (value ?? '').toString();
  }

  static Widget heading(
      String title,
      String subtitle,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SKINSYNC / SKIN LIBRARY',
          style: TextStyle(
            color: sage,
            fontSize: 11,
            letterSpacing: 1.3,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 17),
        Text(
          title,
          style: const TextStyle(
            color: forest,
            fontSize: 36,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          subtitle,
          style: const TextStyle(
            color: muted,
            fontSize: 14,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 25),
      ],
    );
  }

  static Widget empty(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.spa_outlined,
            size: 40,
            color: sage,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  static Widget action(
      String label,
      VoidCallback onPressed, {
        IconData icon = Icons.arrow_forward,
      }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: forest,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  static Widget productImage(
      Map<String, dynamic> product, {
        double width = 95,
        double height = 110,
      }) {
    final path = text(product['image_path']);

    if (!path.startsWith('https://')) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE6ECE5),
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(
          Icons.spa_outlined,
          size: 36,
          color: sage,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Image.network(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            color: const Color(0xFFE6ECE5),
            child: const Icon(
              Icons.image_not_supported_outlined,
              color: sage,
            ),
          );
        },
      ),
    );
  }

  static Widget productCard(
      BuildContext context,
      Map<String, dynamic> product,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => go(
            context,
            37,
            arguments: product,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                productImage(product),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        text(product['brand']).toUpperCase(),
                        style: const TextStyle(
                          color: sage,
                          letterSpacing: 1,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        text(product['name']),
                        style: const TextStyle(
                          color: forest,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        text(product['description']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: muted,
                          height: 1.4,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: forest,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget ingredientCard(
      BuildContext context,
      Map<String, dynamic> ingredient,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(19),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(13),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE6ECE5),
          child: Icon(
            Icons.science_outlined,
            color: forest,
          ),
        ),
        title: Text(
          text(ingredient['name']),
          style: const TextStyle(
            color: forest,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          text(ingredient['description']),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: forest,
        ),
        onTap: () => go(
          context,
          40,
          arguments: ingredient,
        ),
      ),
    );
  }
}

// Shared layout for all nine Product screens.
class ProductPage extends StatelessWidget {
  const ProductPage({
    super.key,
    required this.title,
    required this.children,
    this.actions,
    this.currentScreenId,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  // Optional override. Normally the current route
  // determines the screen ID automatically.
  final int? currentScreenId;

  int getRouteId(BuildContext context) {
    if (currentScreenId != null) {
      return currentScreenId!;
    }

    final routeName =
        ModalRoute.of(context)?.settings.name ?? '';

    final id = int.tryParse(routeName.split('/').last);

    return id ?? 34;
  }

  void goBack(BuildContext context, int screenId) {
    final navigator = Navigator.of(context);

    // Nested product screens return to the previous page.
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    // Product Discovery may be a root-level tab.
    // In that case, send the user to Home.
    if (screenId == 34) {
      AppRouter.go(context, 9, replace: true);
    } else {
      // Nested page opened as a root route:
      // return to Product Discovery instead.
      AppRouter.go(context, 34, replace: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenId = getRouteId(context);

    return Scaffold(
      backgroundColor: ProductUi.cream,

      appBar: AppBar(
        backgroundColor: ProductUi.cream,
        foregroundColor: ProductUi.forest,
        centerTitle: true,
        elevation: 0,

        // Working top-left back arrow.
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
          ),
          onPressed: () => goBack(
            context,
            screenId,
          ),
        ),

        title: Text(title),
        actions: actions,
      ),

      // The same five tabs as the Home Dashboard.
      bottomNavigationBar: SkinSyncBottomNav(
        currentScreenId: screenId,
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            22, 20, 22, 35,
          ),
          children: children,
        ),
      ),
    );
  }
}
