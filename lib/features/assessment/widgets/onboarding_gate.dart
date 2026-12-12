
import 'package:flutter/material.dart';

import '../services/onboarding_service.dart';

class OnboardingGate extends StatefulWidget {
  const OnboardingGate({
    super.key,
    required this.homeBuilder,
    required this.photoBuilder,
    required this.questionsBuilder,
    required this.reviewBuilder,
  });

  final WidgetBuilder homeBuilder;
  final WidgetBuilder photoBuilder;

  final Widget Function(
      BuildContext context,
      String assessmentId,
      ) questionsBuilder;

  final Widget Function(
      BuildContext context,
      String assessmentId,
      ) reviewBuilder;

  @override
  State<OnboardingGate> createState() =>
      _OnboardingGateState();
}

class _OnboardingGateState
    extends State<OnboardingGate> {
  final _service = OnboardingService();

  late Future<OnboardingState> _stateFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _stateFuture = _service.getState();
  }

  void _retry() {
    setState(_reload);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<OnboardingState>(
      future: _stateFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState !=
            ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Unable to load your skin profile.',
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _retry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final state = snapshot.data!;

        switch (state.stage) {
          case OnboardingStage.completed:
            return widget.homeBuilder(context);

          case OnboardingStage.questionsReady:
            final id = state.assessmentId;

            if (id == null) {
              return widget.photoBuilder(context);
            }

            return widget.questionsBuilder(
              context,
              id,
            );

          case OnboardingStage.reviewReady:
            final id = state.assessmentId;

            if (id == null) {
              return widget.photoBuilder(context);
            }

            return widget.reviewBuilder(
              context,
              id,
            );

          case OnboardingStage.notStarted:
            return widget.photoBuilder(context);
        }
      },
    );
  }
}
