
import 'package:flutter/material.dart';

class ErrorScreen extends StatefulWidget {
  const ErrorScreen({
    super.key,
    this.title = 'Something went wrong.',
    this.description =
    'We could not complete your request. '
        'Please check your connection and try again.',
    this.errorCode,
    this.onRetry,
  });

  final String title;
  final String description;
  final String? errorCode;
  final Future<void> Function()? onRetry;

  @override
  State<ErrorScreen> createState() => _ErrorScreenState();
}

class _ErrorScreenState extends State<ErrorScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  bool retrying = false;
  String? retryError;

  Future<void> retry() async {
    if (retrying) return;

    if (widget.onRetry == null) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      } else {
        goHome();
      }
      return;
    }

    setState(() {
      retrying = true;
      retryError = null;
    });

    try {
      await widget.onRetry!();
    } catch (_) {
      if (mounted) {
        setState(() {
          retryError =
          'The request still could not be completed.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => retrying = false);
      }
    }
  }

  void goHome() {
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
        title: const Text('Something Went Wrong'),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: forest,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 25,
              vertical: 30,
            ),
            child: Column(
              children: [
                const Text(
                  'SKINSYNC / SUPPORT',
                  style: TextStyle(
                    color: sage,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.3,
                  ),
                ),

                const SizedBox(height: 38),

                Container(
                  width: 156,
                  height: 156,
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(46),
                  ),
                  child: const Icon(
                    Icons.cloud_off_outlined,
                    size: 73,
                    color: forest,
                  ),
                ),

                const SizedBox(height: 32),

                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: forest,
                    fontSize: 37,
                    height: 1.17,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  widget.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 15,
                    height: 1.65,
                  ),
                ),

                if (widget.errorCode != null) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius:
                      BorderRadius.circular(24),
                    ),
                    child: Text(
                      'Reference: ${widget.errorCode}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],

                if (retryError != null) ...[
                  const SizedBox(height: 18),
                  Text(
                    retryError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFAA5555),
                    ),
                  ),
                ],

                const SizedBox(height: 35),

                SizedBox(
                  width: double.infinity,
                  height: 57,
                  child: ElevatedButton.icon(
                    onPressed: retrying ? null : retry,
                    icon: retrying
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.refresh_outlined),
                    label: Text(
                      retrying ? 'Trying again...' : 'Try Again',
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

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton.icon(
                    onPressed: goHome,
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to Home'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: forest,
                      side: const BorderSide(color: forest),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(17),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 27),

                const Text(
                  'Your skin journey can continue when '
                      'the connection is restored.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sage,
                    fontSize: 12,
                    height: 1.5,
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
