
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Color cream = Color(0xFFE8D8C6);
  static const Color forest = Color(0xFF2D4A3E);
  static const Color sage = Color(0xFF78917C);

  @override
  void initState() {
    super.initState();
    checkLoginStatus();
  }

  Future<void> checkLoginStatus() async {
    // Display the splash briefly.
    await Future.delayed(const Duration(milliseconds: 900));

    final auth = Supabase.instance.client.auth;

    // Supabase restores saved sessions during initialize().
    final session = auth.currentSession;

    if (!mounted) return;

    if (session == null) {
      // No saved login session.
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/screen/4',
            (route) => false,
      );
      return;
    }

    // A saved session exists.
    // Supabase handles token refresh automatically.
    // Do not log users out just because they are offline.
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
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 135,
                height: 135,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5ECE3),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  color: forest,
                  size: 70,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'SkinSync',
                style: TextStyle(
                  color: forest,
                  fontSize: 45,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'YOUR SKIN STUDIO',
                style: TextStyle(
                  color: sage,
                  fontSize: 12,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 35),
              const CircularProgressIndicator(
                color: forest,
                strokeWidth: 2.5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
