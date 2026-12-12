
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LogoutConfirmationScreen extends StatefulWidget {
  const LogoutConfirmationScreen({super.key});

  @override
  State<LogoutConfirmationScreen> createState() =>
      _LogoutConfirmationScreenState();
}

class _LogoutConfirmationScreenState
    extends State<LogoutConfirmationScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  bool loggingOut = false;
  String? error;

  Future<void> logout() async {
    if (loggingOut) return;

    setState(() {
      loggingOut = true;
      error = null;
    });

    try {
      await Supabase.instance.client.auth.signOut();

      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/screen/4',
            (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'Could not sign out. Please try again.';
        loggingOut = false;
      });
    }
  }

  void cancel() {
    if (loggingOut) return;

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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !loggingOut,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: const Text('Sign Out'),
          centerTitle: true,
          backgroundColor: cream,
          foregroundColor: forest,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              children: [
                const Text(
                  'SKINSYNC / YOUR SKIN STUDIO',
                  style: TextStyle(
                    color: sage,
                    letterSpacing: 1.3,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  width: 155,
                  height: 155,
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(45),
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    size: 68,
                    color: forest,
                  ),
                ),
                const SizedBox(height: 33),
                const Text(
                  'Leaving so soon?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 38,
                    color: forest,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Your saved skincare routines, '
                      'journal entries, and progress photos '
                      'will remain in your SkinSync account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 28),
                if (error != null) ...[
                  Text(
                    error!,
                    style: const TextStyle(
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: loggingOut ? null : logout,
                    icon: loggingOut
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(Icons.logout),
                    label: Text(
                      loggingOut
                          ? 'Signing out...'
                          : 'Yes, Sign Out',
                    ),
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
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: loggingOut ? null : cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: forest,
                      side: const BorderSide(color: forest),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(17),
                      ),
                    ),
                    child: const Text('Stay in SkinSync'),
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
