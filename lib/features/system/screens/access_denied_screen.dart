
import 'package:flutter/material.dart';

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({
    super.key,
    this.message =
    'You do not have permission to access this section. '
        'Please contact an administrator if you believe '
        'this is a mistake.',
  });

  final String message;

  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  void backOrHome(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/screen/9',
            (route) => false,
      );
    }
  }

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
        title: const Text('Access Restricted'),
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
                  'SKINSYNC / PRIVACY & SECURITY',
                  style: TextStyle(
                    color: sage,
                    letterSpacing: 1.2,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 40),

                Container(
                  width: 165,
                  height: 165,
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(48),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6ECE5),
                          borderRadius:
                          BorderRadius.circular(34),
                        ),
                      ),
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: forest,
                        size: 63,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 35),

                const Text(
                  'This space is\nprotected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: forest,
                    fontSize: 39,
                    height: 1.15,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 15,
                    height: 1.65,
                  ),
                ),

                const SizedBox(height: 32),

                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: forest,
                        size: 30,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'SkinSync protects private account '
                              'information and restricts admin tools '
                              'to authorized users.',
                          style: TextStyle(
                            color: muted,
                            fontSize: 13,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 57,
                  child: ElevatedButton.icon(
                    onPressed: () => goHome(context),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Go to Home'),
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

                const SizedBox(height: 12),

                TextButton(
                  onPressed: () => backOrHome(context),
                  child: const Text(
                    'Go Back',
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
