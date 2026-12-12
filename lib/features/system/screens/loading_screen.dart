
import 'package:flutter/material.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({
    super.key,
    this.message = 'Preparing your skin studio...',
  });

  final String message;

  @override
  State<LoadingScreen> createState() =>
      _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  late AnimationController controller;
  late Animation<double> pulse;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    pulse = Tween<double>(
      begin: 0.88,
      end: 1.1,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 30,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: pulse,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: pulse.value,
                      child: child,
                    );
                  },
                  child: Container(
                    height: 124,
                    width: 124,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5ECE3),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Icon(
                      Icons.spa_outlined,
                      size: 65,
                      color: forest,
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                const Text(
                  'SkinSync',
                  style: TextStyle(
                    color: forest,
                    fontSize: 43,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'YOUR SKIN STUDIO',
                  style: TextStyle(
                    color: sage,
                    fontSize: 12,
                    letterSpacing: 2.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 36),
                const SizedBox(
                  height: 30,
                  width: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: forest,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 45),
                const Text(
                  'A little care, every day.',
                  style: TextStyle(
                    color: sage,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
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
