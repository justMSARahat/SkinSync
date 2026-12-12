
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class EveningRoutineScreen extends StatefulWidget {
  const EveningRoutineScreen({super.key});

  @override
  State<EveningRoutineScreen> createState() =>
      _EveningRoutineScreenState();
}

class _EveningRoutineScreenState
    extends State<EveningRoutineScreen> {
  final supabase = Supabase.instance.client;

  // Evening routine data
  List<Map<String, dynamic>> steps = [];
  Set<String> completedSteps = {};

  bool isLoading = true;
  bool isSaving = false;
  bool isSettingUp = false;
  String? errorMessage;

  // Suggested steps, not automatically assigned.
  final List<String> starterSteps = [
    'Cleanser',
    'Double Cleansing',
    'Toner',
    'Treatment',
    'Moisturizer',
  ];

  @override
  void initState() {
    super.initState();
    loadRoutine();
  }

  // Get today's date.
  String get today {
    final now = DateTime.now();

    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');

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

  // Load routine steps and today's completion records.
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
      // Get the enabled evening steps.
      final savedSteps = await supabase
          .from('user_routine_steps')
          .select('id, step_name, step_order')
          .eq('user_id', user.id)
          .eq('period', 'Evening')
          .eq('is_enabled', true)
          .order('step_order');

      // Get today's completed evening steps.
      final savedCompletions = await supabase
          .from('routine_step_completions')
          .select('step_name')
          .eq('user_id', user.id)
          .eq('period', 'Evening')
          .eq('routine_date', today);

      if (!mounted) return;

      final activeNames = savedSteps
          .map((step) => step['step_name'] as String)
          .toSet();

      setState(() {
        steps = List<Map<String, dynamic>>.from(savedSteps);

        completedSteps = savedCompletions
            .map((row) => row['step_name'] as String)
            .where(activeNames.contains)
            .toSet();

        isLoading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = error.message;
      });
    } catch (error) {
      debugPrint('Evening routine loading error: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load your evening routine.';
      });
    }
  }

  // Create a starter evening routine.
  Future<void> setupEveningRoutine() async {
    final user = supabase.auth.currentUser;

    if (user == null || isSettingUp) return;

    setState(() {
      isSettingUp = true;
    });

    var created = false;

    try {
      // Avoid creating a second routine.
      final existing = await supabase
          .from('user_routine_steps')
          .select('id')
          .eq('user_id', user.id)
          .eq('period', 'Evening')
          .limit(1);

      if (existing.isNotEmpty) {
        if (mounted) {
          showMessage(
            'An evening routine already exists. '
                'Open Customize Routine to edit it.',
          );
        }
        return;
      }

      final newSteps = <Map<String, dynamic>>[];

      for (int i = 0; i < starterSteps.length; i++) {
        newSteps.add({
          'user_id': user.id,
          'period': 'Evening',
          'step_name': starterSteps[i],
          'step_order': i + 1,
          'is_enabled': true,
        });
      }

      await supabase
          .from('user_routine_steps')
          .insert(newSteps);

      created = true;
    } on PostgrestException catch (error) {
      if (mounted) showMessage(error.message);
    } catch (error) {
      debugPrint('Evening setup error: $error');

      if (mounted) {
        showMessage('Could not create your evening routine.');
      }
    } finally {
      if (mounted) {
        setState(() => isSettingUp = false);
      }
    }

    if (created && mounted) {
      showMessage('Evening routine created!');
      await loadRoutine();
    }
  }

  // Mark a step completed or undo its completion.
  Future<void> toggleStep(String stepName) async {
    final user = supabase.auth.currentUser;

    if (user == null || isSaving) return;

    final wasCompleted = completedSteps.contains(stepName);

    setState(() {
      isSaving = true;
    });

    try {
      if (wasCompleted) {
        // Remove today's completion.
        await supabase
            .from('routine_step_completions')
            .delete()
            .eq('user_id', user.id)
            .eq('routine_date', today)
            .eq('period', 'Evening')
            .eq('step_name', stepName);
      } else {
        // Save today's completion.
        await supabase
            .from('routine_step_completions')
            .upsert({
          'user_id': user.id,
          'routine_date': today,
          'period': 'Evening',
          'step_name': stepName,
        });
      }

      if (!mounted) return;

      setState(() {
        if (wasCompleted) {
          completedSteps.remove(stepName);
        } else {
          completedSteps.add(stepName);
        }
      });
    } on PostgrestException catch (error) {
      if (mounted) showMessage(error.message);
    } catch (error) {
      debugPrint('Evening completion error: $error');

      if (mounted) {
        showMessage('Could not update your progress.');
      }
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  void goTo(int screenId, {bool replace = false}) {
    AppRouter.go(context, screenId, replace: replace);
  }

  // Build a single routine step.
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
        onTap: () {
          if (!isSaving) toggleStep(name);
        },
        child: Row(
          children: [
            Container(
              height: 39,
              width: 39,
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
                    isCompleted
                        ? 'Completed tonight'
                        : 'Tap to complete',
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

  // Bottom navigation item.
  Widget navItem(
      IconData icon,
      String label,
      int screenId,
      ) {
    final selected = screenId == 26;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        if (!isSaving && !isSettingUp) {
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

  // Original five-item SkinSync navigation.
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
          'Evening Routine',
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
                    'A gentle end\nto your day.',
                    style: AppTextStyles.display(35),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'Unwind, restore, and care for your skin.',
                    style: AppTextStyles.muted(13),
                  ),

                  const SizedBox(height: 25),

                  // Evening progress card.
                  SkinCard(
                    color: AppColors.mist,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.nights_stay_outlined,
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
                                'EVENING RITUAL',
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

                  // Real completion progress.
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
                        ? 'Your evening routine is not set up yet.'
                        : '$completed of $total completed today',
                    style: AppTextStyles.muted(12),
                  ),

                  const SizedBox(height: 28),

                  Text(
                    'YOUR EVENING STEPS',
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
                            Icons.nights_stay_outlined,
                            color: AppColors.forest,
                            size: 48,
                          ),

                          const SizedBox(height: 14),

                          Text(
                            'Your evening ritual',
                            style: AppTextStyles.display(25),
                          ),

                          const SizedBox(height: 12),

                          Text(
                            'Create five starter steps '
                                'and customize them to suit your skin.',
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
                        'Set up evening routine',
                        onTap: setupEveningRoutine,
                      ),
                  ] else ...[
                    ...List.generate(
                      steps.length,
                      routineStep,
                    ),

                    const SizedBox(height: 20),

                    if (total > 0 && completed == total)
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
                              'Evening ritual complete!',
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

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
