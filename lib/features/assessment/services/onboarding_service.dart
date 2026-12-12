
import 'package:supabase_flutter/supabase_flutter.dart';

enum OnboardingStage {
  notStarted,
  questionsReady,
  reviewReady,
  completed,
}

class OnboardingState {
  const OnboardingState({
    required this.stage,
    this.assessmentId,
    this.completedAt,
  });

  final OnboardingStage stage;
  final String? assessmentId;
  final DateTime? completedAt;

  bool get isCompleted =>
      stage == OnboardingStage.completed;

  factory OnboardingState.fromJson(
      Map<String, dynamic> json,
      ) {
    final status =
        json['onboarding_status'] as String? ??
            'not_started';

    final stage = switch (status) {
      'questions_ready' =>
      OnboardingStage.questionsReady,
      'review_ready' =>
      OnboardingStage.reviewReady,
      'completed' =>
      OnboardingStage.completed,
      _ => OnboardingStage.notStarted,
    };

    return OnboardingState(
      stage: stage,
      assessmentId:
      json['assessment_id'] as String?,
      completedAt: DateTime.tryParse(
        json['completed_at']?.toString() ?? '',
      ),
    );
  }
}

class OnboardingService {
  OnboardingService({
    SupabaseClient? client,
  }) : _client =
      client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<OnboardingState> getState() async {
    if (_client.auth.currentUser == null) {
      throw StateError('User is not signed in.');
    }

    final response = await _client.rpc(
      'skinsync_get_onboarding_state',
    );

    final rows = (response as List)
        .map(
          (row) => Map<String, dynamic>.from(
        row as Map,
      ),
    )
        .toList();

    if (rows.isEmpty) {
      throw StateError(
        'No profile found for this account. '
            'Check your profile creation trigger.',
      );
    }

    return OnboardingState.fromJson(rows.first);
  }

  Future<void> confirmSetup({
    required String assessmentId,
    required bool applyRoutine,
  }) async {
    if (_client.auth.currentUser == null) {
      throw StateError('User is not signed in.');
    }

    await _client.rpc(
      'skinsync_confirm_initial_setup',
      params: {
        'p_assessment_id': assessmentId,
        'p_apply_routine': applyRoutine,
      },
    );

    final state = await getState();

    if (!state.isCompleted) {
      throw StateError(
        'Onboarding completion was not confirmed.',
      );
    }
  }
}
