
import 'package:flutter/material.dart';

class PageNotFoundScreen extends StatelessWidget {
  const PageNotFoundScreen({super.key});

  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  void goHome(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/screen/9',
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.settings.name;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Page Not Found'),
        backgroundColor: cream,
        foregroundColor: forest,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              children: [
                const Text(
                  'SKINSYNC / NAVIGATION',
                  style: TextStyle(
                    color: sage,
                    fontSize: 11,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 35),

                Container(
                  width: 175,
                  height: 175,
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(52),
                  ),
                  child: const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 93,
                        color: sage,
                      ),
                      Positioned(
                        right: 28,
                        top: 28,
                        child: Icon(
                          Icons.help_outline,
                          color: forest,
                          size: 37,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  '404',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: forest,
                    fontSize: 76,
                    height: 1,
                    fontWeight: FontWeight.w300,
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'A little off\nthe path.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: forest,
                    fontSize: 37,
                    height: 1.13,
                  ),
                ),

                const SizedBox(height: 14),

                const Text(
                  'This page does not exist or may have '
                      'moved somewhere else in SkinSync.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: muted,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),

                if (route != null &&
                    route.length < 150) ...[
                  const SizedBox(height: 17),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius:
                      BorderRadius.circular(14),
                    ),
                    child: Text(
                      route,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: sage,
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                SizedBox(
                  height: 57,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => goHome(context),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Return Home'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: forest,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(17),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 11),

                TextButton(
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      goHome(context);
                    }
                  },
                  child: const Text(
                    'Previous Page',
                    style: TextStyle(color: forest),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
