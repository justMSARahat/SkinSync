
import 'package:flutter/material.dart';

class EmptyStateScreen extends StatelessWidget {
  const EmptyStateScreen({
    super.key,
    this.title = 'Nothing here yet.',
    this.description =
    'Your skincare journey is just beginning. '
        'New moments will appear here as you explore SkinSync.',
    this.icon = Icons.spa_outlined,
    this.buttonText = 'Explore SkinSync',
    this.onAction,
  });

  final String title;
  final String description;
  final IconData icon;
  final String buttonText;
  final VoidCallback? onAction;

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
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Empty State'),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: forest,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              children: [
                const Text(
                  'SKINSYNC / YOUR SKIN STUDIO',
                  style: TextStyle(
                    color: sage,
                    letterSpacing: 1.4,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 42),

                Container(
                  height: 170,
                  width: 170,
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 117,
                        width: 117,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6ECE5),
                          borderRadius: BorderRadius.circular(38),
                        ),
                      ),
                      Icon(
                        icon,
                        size: 65,
                        color: forest,
                      ),
                      const Positioned(
                        top: 25,
                        right: 23,
                        child: Icon(
                          Icons.auto_awesome,
                          size: 20,
                          color: sage,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 36),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 37,
                    height: 1.16,
                    fontWeight: FontWeight.w400,
                    color: forest,
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),

                const SizedBox(height: 35),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.favorite_border,
                        color: forest,
                        size: 25,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Every skincare journey starts '
                              'with one small step.',
                          style: TextStyle(
                            color: muted,
                            height: 1.5,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 57,
                  child: ElevatedButton.icon(
                    onPressed: onAction ??
                            () => goHome(context),
                    icon: const Icon(
                      Icons.arrow_forward,
                      size: 19,
                    ),
                    label: Text(buttonText),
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

                const SizedBox(height: 13),

                TextButton(
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      goHome(context);
                    }
                  },
                  child: const Text(
                    'Go back',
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
