
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class MorningRoutineScreen extends StatefulWidget {
  const MorningRoutineScreen({super.key});

  @override
  State<MorningRoutineScreen> createState() =>
      _MorningRoutineScreenState();
}

class _MorningRoutineScreenState
    extends State<MorningRoutineScreen> {
  final supabase = Supabase.instance.client;

  final List<Map<String, dynamic>> steps = [];
  final Set<String> completedSteps = {};

  bool isLoading = true;
  bool isSaving = false;
  bool isSettingUp = false;
  String? errorMessage;

  // Starter steps are saved only when the user chooses.
  final List<String> starterSteps = [
    'Cleanser',
    'Toner',
    'Serum',
    'Moisturizer',
    'Sunscreen',
  ];

  @override
  void initState() {
    super.initState();
    loadRoutine();
  }

  // Date according to the user's device.
  String get today {
    final date = DateTime.now();

    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  int get total => steps.length;

  int get completed => completedSteps.length;

  double get progress {
    if (total == 0) return 0;
    return completed / total;
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Load the user's saved steps and today's progress.
  Future<void> loadRoutine() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Please log in to view your routine.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final savedSteps = await supabase
          .from('user_routine_steps')
          .select('id, step_name, step_order')
          .eq('user_id', user.id)
          .eq('period', 'Morning')
          .eq('is_enabled', true)
          .order('step_order');

      final savedCompletions = await supabase
          .from('routine_step_completions')
          .select('step_name')
          .eq('user_id', user.id)
          .eq('period', 'Morning')
          .eq('routine_date', today);

      if (!mounted) return;

      final activeNames = savedSteps
          .map((step) => step['step_name'] as String)
          .toSet();

      setState(() {
        steps
          ..clear()
          ..addAll(savedSteps);

        completedSteps
          ..clear()
          ..addAll(
            savedCompletions
                .map((row) => row['step_name'] as String)
                .where(activeNames.contains),
          );

        isLoading = false;
      });
    } catch (error) {
      debugPrint('Load morning routine: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Could not load your morning routine.';
      });
    }
  }

  // Create starter steps in the online database.
  Future<void> setupMorningRoutine() async {
    final user = supabase.auth.currentUser;

    if (user == null || isSettingUp) return;

    setState(() => isSettingUp = true);

    try {
      final existing = await supabase
          .from('user_routine_steps')
          .select('id')
          .eq('user_id', user.id)
          .eq('period', 'Morning')
          .limit(1);

      if (existing.isNotEmpty) {
        if (mounted) {
          showMessage(
            'A morning routine already exists. '
                'Use Customize Routine to change it.',
          );
        }
        return;
      }

      final newSteps = <Map<String, dynamic>>[];

      for (int index = 0; index < starterSteps.length; index++) {
        newSteps.add({
          'user_id': user.id,
          'period': 'Morning',
          'step_name': starterSteps[index],
          'step_order': index + 1,
          'is_enabled': true,
        });
      }

      await supabase
          .from('user_routine_steps')
          .insert(newSteps);

      if (!mounted) return;

      showMessage('Morning routine created!');
    } on PostgrestException catch (error) {
      if (!mounted) return;
      showMessage(error.message);
    } catch (error) {
      if (!mounted) return;
      showMessage('Could not create your routine.');
    } finally {
      if (mounted) {
        setState(() => isSettingUp = false);
        await loadRoutine();
      }
    }
  }

  // Save or remove a step completion.
  Future<void> toggleStep(String stepName) async {
    final user = supabase.auth.currentUser;

    if (user == null || isSaving) return;

    final alreadyCompleted = completedSteps.contains(stepName);

    setState(() => isSaving = true);

    try {
      if (alreadyCompleted) {
        // Uncheck: remove today's completion.
        await supabase
            .from('routine_step_completions')
            .delete()
            .eq('user_id', user.id)
            .eq('routine_date', today)
            .eq('period', 'Morning')
            .eq('step_name', stepName);
      } else {
        // Check: save today's completion.
        await supabase
            .from('routine_step_completions')
            .insert({
          'user_id': user.id,
          'routine_date': today,
          'period': 'Morning',
          'step_name': stepName,
        });
      }

      if (!mounted) return;

      setState(() {
        if (alreadyCompleted) {
          completedSteps.remove(stepName);
        } else {
          completedSteps.add(stepName);
        }
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      showMessage(error.message);
    } catch (error) {
      if (!mounted) return;
      showMessage('Could not update your progress.');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  void goTo(int screenId, {bool replace = false}) {
    AppRouter.go(context, screenId, replace: replace);
  }

  // One skincare routine step.
  Widget routineStep(int index) {
    final step = steps[index];
    final name = step['step_name'] as String;
    final isCompleted = completedSteps.contains(name);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SkinCard(
        color: isCompleted
            ? AppColors.mist
            : AppColors.paper,
        onTap: isSaving ? null : () => toggleStep(name),
        child: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: AppColors.sand,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '${index + 1}'.padLeft(2, '0'),
                  style: AppTextStyles.label(13),
                ),
              ),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.body(15).copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    isCompleted ? 'Completed today' : 'Tap to complete',
                    style: AppTextStyles.muted(12),
                  ),
                ],
              ),
            ),

            Icon(
              isCompleted
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: AppColors.forest,
              size: 27,
            ),
          ],
        ),
      ),
    );
  }

  // Bottom navigation button.
  Widget navItem(
      IconData icon,
      String label,
      int screenId,
      ) {
    final selected = screenId == 26;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        if (!isSaving) {
          goTo(screenId, replace: true);
        }
      },
      child: SizedBox(
        width: 67,
        height: 55,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected
                  ? AppColors.forest
                  : AppColors.plum,
            ),

            const SizedBox(height: 3),

            Text(
              label,
              style: AppTextStyles.label(10).copyWith(
                color: AppColors.forest,
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Original five-item navigation.
  Widget buildBottomNav() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 5, 4, 4),
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(
            top: BorderSide(color: AppColors.sand),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            navItem(Icons.home_outlined, 'Home', 9),
            navItem(
              Icons.center_focus_strong,
              'Analyze',
              16,
            ),
            navItem(Icons.spa_outlined, 'Routine', 26),
            navItem(
              Icons.local_mall_outlined,
              'Products',
              34,
            ),
            navItem(Icons.person_outline, 'Profile', 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      bottomNavigationBar: buildBottomNav(),

      appBar: AppBar(
        backgroundColor: AppColors.cream,
        centerTitle: true,
        title: Text(
          'Morning Routine',
          style: AppTextStyles.body(14),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.tune,
              color: AppColors.forest,
            ),
            onPressed: () => goTo(33),
          ),
        ],
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: isLoading
                ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.forest,
              ),
            )
                : RefreshIndicator(
              color: AppColors.forest,
              onRefresh: loadRoutine,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  24, 22, 24, 38,
                ),
                children: [
                  Text(
                    'SKINSYNC / YOUR SKIN STUDIO',
                    style: AppTextStyles.label(10),
                  ),

                  const SizedBox(height: 15),

                  Text(
                    'A fresh start\nfor your skin.',
                    style: AppTextStyles.display(35),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'A little care to begin your day.',
                    style: AppTextStyles.muted(13),
                  ),

                  const SizedBox(height: 25),

                  // Botanical morning card.
                  SkinCard(
                    color: AppColors.mist,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.wb_sunny_outlined,
                          size: 58,
                          color: AppColors.forest,
                        ),

                        const SizedBox(width: 18),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MORNING RITUAL',
                                style: AppTextStyles.label(11),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                '$completed of $total steps',
                                style: AppTextStyles.display(24),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Live progress indicator.
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(10),
                    backgroundColor: AppColors.sand,
                    color: AppColors.forest,
                  ),

                  const SizedBox(height: 13),

                  Text(
                    total == 0
                        ? 'Your routine is not set up yet.'
                        : '$completed of $total completed today',
                    style: AppTextStyles.muted(12),
                  ),

                  const SizedBox(height: 28),

                  Text(
                    'YOUR MORNING STEPS',
                    style: AppTextStyles.label(12),
                  ),

                  const SizedBox(height: 16),

                  if (errorMessage != null) ...[
                    SkinNotice(errorMessage!),
                    const SizedBox(height: 18),
                    SkinButton(
                      'Try again',
                      onTap: loadRoutine,
                    ),
                  ] else if (steps.isEmpty) ...[
                    SkinCard(
                      color: AppColors.paper,
                      child: Column(
                        children: [
                          const Icon(
                            Icons.spa_outlined,
                            color: AppColors.forest,
                            size: 48,
                          ),

                          const SizedBox(height: 14),

                          Text(
                            'Begin your ritual',
                            style: AppTextStyles.display(25),
                          ),

                          const SizedBox(height: 12),

                          Text(
                            'Set up five starter steps, '
                                'then customize them as you like.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.muted(13),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    if (isSettingUp)
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.forest,
                        ),
                      )
                    else
                      SkinButton(
                        'Set up morning routine',
                        onTap: setupMorningRoutine,
                      ),
                  ] else ...[
                    ...List.generate(
                      steps.length,
                      routineStep,
                    ),

                    const SizedBox(height: 20),

                    if (completed == total)
                      SkinCard(
                        color: AppColors.mist,
                        onTap: () => goTo(31),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              color: AppColors.forest,
                              size: 37,
                            ),

                            const SizedBox(height: 12),

                            Text(
                              'Morning ritual complete!',
                              style: AppTextStyles.display(23),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              'Tap to view your routine summary.',
                              style: AppTextStyles.muted(12),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 20),

                    SkinButton(
                      'Customize routine',
                      outlined: true,
                      onTap: () => goTo(33),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
