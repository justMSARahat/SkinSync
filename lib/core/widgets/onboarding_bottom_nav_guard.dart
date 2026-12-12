
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Displays the original bottom navigation only after
/// the user has completed their initial AI assessment.
///
/// The existing navigation widget is supplied through
/// [navigationBar], so its original design is preserved.
class OnboardingBottomNavGuard extends StatefulWidget {
  const OnboardingBottomNavGuard({
    super.key,
    required this.navigationBar,
  });

  final Widget navigationBar;

  @override
  State<OnboardingBottomNavGuard> createState() =>
      _OnboardingBottomNavGuardState();
}

class _OnboardingBottomNavGuardState
    extends State<OnboardingBottomNavGuard> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  late Future<bool> _completionFuture;

  @override
  void initState() {
    super.initState();
    _completionFuture = _checkCompletion();
  }

  Future<bool> _checkCompletion() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      return false;
    }

    try {
      final response = await _supabase.rpc(
        'skinsync_get_onboarding_state',
      );

      if (response is! List ||
          response.isEmpty) {
        return false;
      }

      final state = Map<String, dynamic>.from(
        response.first as Map,
      );

      return state['onboarding_status'] ==
          'completed';
    } catch (error) {
      debugPrint(
        'Failed to check onboarding status: $error',
      );

      // Fail closed: never reveal navigation when
      // completion cannot be verified.
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _completionFuture,
      builder: (context, snapshot) {
        final isCompleted =
            snapshot.connectionState ==
                ConnectionState.done &&
                snapshot.data == true;

        if (!isCompleted) {
          return const SizedBox.shrink();
        }

        return widget.navigationBar;
      },
    );
  }
}
