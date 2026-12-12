
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

class NoInternetScreen extends StatefulWidget {
  const NoInternetScreen({super.key});

  @override
  State<NoInternetScreen> createState() =>
      _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen> {
  // SkinSync Botanical Theme
  static const Color cream = Color(0xFFE8D8C6);
  static const Color forest = Color(0xFF2D4A3E);
  static const Color paper = Color(0xFFFAF8F4);
  static const Color sage = Color(0xFF78917C);
  static const Color muted = Color(0xFF886F6D);

  // Your SkinSync Supabase project URL.
  // Update this if you change Supabase projects.
  static const String supabaseUrl =
      'https://kchoudhzzufsvmxggvmd.supabase.co';

  bool checking = false;

  String message =
      'SkinSync could not connect to the internet. '
      'Please check your connection and try again.';

  // Check whether the Supabase server is reachable.
  Future<bool> testConnection() async {
    final uri = Uri.parse(
      '$supabaseUrl/auth/v1/health',
    );

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);

    try {
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 10));

      final response = await request
          .close()
          .timeout(const Duration(seconds: 10));

      final statusCode = response.statusCode;

      await response.drain<void>();

      // 2xx means a successful HTTP response.
      // 3xx and 4xx still indicate the host responded.
      return statusCode >= 200 && statusCode < 500;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } on HandshakeException {
      return false;
    } on HttpException {
      return false;
    } catch (error) {
      debugPrint('Connection check failed: $error');
      return false;
    } finally {
      client.close(force: true);
    }
  }

  // Try reconnecting.
  Future<void> retryConnection() async {
    if (checking) return;

    setState(() {
      checking = true;
      message = 'Checking your connection...';
    });

    final connected = await testConnection();

    if (!mounted) return;

    setState(() {
      checking = false;

      if (connected) {
        message = 'Connection restored successfully.';
      } else {
        message =
        'Still unable to connect to SkinSync. '
            'Check your Wi-Fi, mobile data, VPN, or DNS settings.';
      }
    });

    if (connected) {
      // Return to the previous screen when possible.
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        // Screen 9 is your authenticated onboarding/home gate.
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/screen/9',
              (route) => false,
        );
      }
    }
  }

  // Reusable troubleshooting row.
  Widget buildHelpItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: const Color(0xFFE6ECE5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: forest,
              size: 23,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: forest,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  subtitle,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,

      appBar: AppBar(
        title: const Text(
          'Connection',
          style: TextStyle(
            color: forest,
            fontSize: 17,
          ),
        ),
        backgroundColor: cream,
        foregroundColor: forest,
        centerTitle: true,
        elevation: 0,
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              25,
              30,
              25,
              40,
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Section label
                const Text(
                  'SKINSYNC / CONNECTION',
                  style: TextStyle(
                    color: sage,
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 35),

                // Illustration
                Container(
                  height: 155,
                  width: 155,
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(47),
                  ),

                  child: Center(
                    child: Container(
                      height: 110,
                      width: 110,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6ECE5),
                        borderRadius: BorderRadius.circular(35),
                      ),
                      child: const Icon(
                        Icons.wifi_off_rounded,
                        size: 62,
                        color: forest,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                // Main heading
                const Text(
                  'Connection\ninterrupted.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: forest,
                    fontSize: 39,
                    fontWeight: FontWeight.w400,
                    height: 1.14,
                  ),
                ),

                const SizedBox(height: 17),

                // Status message
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),

                const SizedBox(height: 32),

                // Troubleshooting card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(21),

                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(23),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Things to check',
                        style: TextStyle(
                          color: forest,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 22),

                      buildHelpItem(
                        icon: Icons.wifi_outlined,
                        title: 'Check your connection',
                        subtitle:
                        'Make sure Wi-Fi or mobile data is enabled.',
                      ),

                      buildHelpItem(
                        icon: Icons.security_outlined,
                        title: 'Check VPN and DNS',
                        subtitle:
                        'VPN or Private DNS settings may block access.',
                      ),

                      buildHelpItem(
                        icon: Icons.restart_alt_outlined,
                        title: 'Restart your connection',
                        subtitle:
                        'Try switching networks or restarting Wi-Fi.',
                      ),

                      buildHelpItem(
                        icon: Icons.refresh_outlined,
                        title: 'Try again',
                        subtitle:
                        'Reconnect after your internet is working.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Retry button
                SizedBox(
                  width: double.infinity,
                  height: 58,

                  child: ElevatedButton.icon(
                    onPressed:
                    checking ? null : retryConnection,

                    icon: checking
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                        : const Icon(
                      Icons.refresh_rounded,
                      size: 22,
                    ),

                    label: Text(
                      checking
                          ? 'Checking Connection...'
                          : 'Try Again',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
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

                const SizedBox(height: 18),

                // Footer
                const Text(
                  'A little care, every day.',
                  textAlign: TextAlign.center,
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
