
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class AnalysisLoadingScreen extends StatefulWidget {
  const AnalysisLoadingScreen({super.key});

  @override
  State<AnalysisLoadingScreen> createState() =>
      _AnalysisLoadingScreenState();
}

class _AnalysisLoadingScreenState
    extends State<AnalysisLoadingScreen> {
  final SupabaseClient supabase =
      Supabase.instance.client;

  Timer? _pollTimer;

  bool isChecking = false;
  bool isNavigating = false;

  String? errorMessage;
  String? assessmentId;

  int checks = 0;

  static const int maxChecks = 60;

  String statusMessage =
      'Preparing your personalized skin assessment...';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final arguments =
        ModalRoute.of(context)?.settings.arguments;

    if (arguments is String &&
        arguments.isNotEmpty) {
      assessmentId = arguments;
    } else if (arguments is Map &&
        arguments['assessmentId'] is String) {
      assessmentId =
      arguments['assessmentId'] as String;
    }

    _startPolling();
  }

  bool _initialized = false;

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();

    setState(() {
      checks = 0;
      errorMessage = null;
      isNavigating = false;
      statusMessage =
      'Preparing your personalized skin assessment...';
    });

    _checkAssessment();

    _pollTimer = Timer.periodic(
      const Duration(seconds: 2),
          (_) {
        if (!isChecking &&
            !isNavigating &&
            mounted) {
          _checkAssessment();
        }
      },
    );
  }

  Future<void> _checkAssessment() async {
    if (isChecking || isNavigating || !mounted) {
      return;
    }

    final user = supabase.auth.currentUser;

    if (user == null) {
      _stopWithError(
        'Your session has expired. Please log in again.',
      );
      return;
    }

    isChecking = true;

    try {
      checks++;

      if (checks > maxChecks) {
        _stopWithError(
          'Analysis is taking longer than expected. '
              'You can retry checking your assessment.',
        );
        return;
      }

      Map<String, dynamic>? assessment;

      if (assessmentId != null) {
        assessment = await supabase
            .from('ai_assessments')
            .select('id, status')
            .eq('id', assessmentId!)
            .eq('user_id', user.id)
            .maybeSingle();
      } else {
        assessment = await supabase
            .from('ai_assessments')
            .select('id, status')
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
      }

      if (!mounted || isNavigating) return;

      if (assessment == null) {
        _stopWithError(
          'No assessment was found. Please upload '
              'your photo to begin.',
        );
        return;
      }

      assessmentId = assessment['id'] as String;

      final status =
          assessment['status']?.toString() ?? '';

      switch (status) {
        case 'questions_ready':
          _navigateTo(17);
          return;

        case 'completed':
          _navigateTo(22);
          return;

        default:
          setState(() {
            statusMessage =
            'Your assessment is being processed...';
          });
      }
    } on PostgrestException catch (error) {
      _stopWithError(
        'Database error: ${error.message}',
      );
    } catch (_) {
      _stopWithError(
        'Unable to check the analysis. '
            'Please check your connection and retry.',
      );
    } finally {
      isChecking = false;
    }
  }

  void _navigateTo(int screenId) {
    if (!mounted || isNavigating) return;

    isNavigating = true;
    _pollTimer?.cancel();

    // Pass the saved assessment ID to the destination.
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/screen/$screenId',
          (route) => false,
      arguments: {
        'assessmentId': assessmentId,
      },
    );
  }

  void _stopWithError(String message) {
    _pollTimer?.cancel();

    if (!mounted) return;

    setState(() {
      errorMessage = message;
    });
  }

  Widget _buildLoadingAnimation() {
    return Container(
      height: 164,
      width: 164,
      decoration: BoxDecoration(
        color: AppColors.mist,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.sand,
          width: 2,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const SizedBox(
            height: 132,
            width: 132,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.forest,
              backgroundColor: AppColors.sand,
            ),
          ),
          const Icon(
            Icons.face_retouching_natural,
            color: AppColors.forest,
            size: 64,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingContent() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLoadingAnimation(),

        const SizedBox(height: 42),

        Text(
          'Understanding your skin',
          textAlign: TextAlign.center,
          style: AppTextStyles.display(30),
        ),

        const SizedBox(height: 16),

        Text(
          statusMessage,
          textAlign: TextAlign.center,
          style: AppTextStyles.muted(14),
        ),

        const SizedBox(height: 34),

        const SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.forest,
          ),
        ),

        const SizedBox(height: 25),

        Text(
          'Your results will appear here when ready.',
          textAlign: TextAlign.center,
          style: AppTextStyles.muted(12),
        ),

        const SizedBox(height: 12),

        Text(
          'AI-assisted skincare guidance, '
              'not a medical diagnosis.',
          textAlign: TextAlign.center,
          style: AppTextStyles.muted(11),
        ),
      ],
    );
  }

  Widget _buildErrorContent() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.info_outline,
          size: 66,
          color: AppColors.forest,
        ),

        const SizedBox(height: 25),

        Text(
          'Analysis unavailable',
          textAlign: TextAlign.center,
          style: AppTextStyles.display(28),
        ),

        const SizedBox(height: 16),

        Text(
          errorMessage ??
              'Something went wrong.',
          textAlign: TextAlign.center,
          style: AppTextStyles.muted(14),
        ),

        const SizedBox(height: 30),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _startPolling,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.paper,
              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(14),
              ),
            ),
            child: const Text('Try again'),
          ),
        ),

        const SizedBox(height: 14),

        TextButton(
          onPressed: () {
            AppRouter.go(
              context,
              19,
              replace: true,
            );
          },
          child: const Text(
            'Back to photo upload',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,

      // No bottom navigation during onboarding.
      bottomNavigationBar: null,

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 24,
              ),
              child: errorMessage == null
                  ? _buildLoadingContent()
                  : _buildErrorContent(),
            ),
          ),
        ),
      ),
    );
  }
}
