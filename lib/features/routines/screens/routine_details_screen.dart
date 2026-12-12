
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class RoutineDetailsScreen extends StatefulWidget {
  const RoutineDetailsScreen({super.key});

  @override
  State<RoutineDetailsScreen> createState() =>
      _RoutineDetailsScreenState();
}

class _RoutineDetailsScreenState extends State<RoutineDetailsScreen> {
  final supabase = Supabase.instance.client;

  String selectedPeriod = 'Morning';

  List<Map<String, dynamic>> steps = [];
  Set<String> completedSteps = {};

  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadRoutine();
  }

  // Today's local calendar date.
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

  void goTo(int screenId, {bool replace = false}) {
    AppRouter.go(context, screenId, replace: replace);
  }

  // Change between morning and evening.
  void changePeriod(String period) {
    if (isSaving || selectedPeriod == period) return;

    setState(() {
      selectedPeriod = period;
      steps = [];
      completedSteps = {};
    });

    loadRoutine();
  }

  // Fetch the actual routine from Supabase.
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

    final period = selectedPeriod;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // Get enabled steps for the selected period.
      final savedSteps = await supabase
          .from('user_routine_steps')
          .select('id, step_name, step_order')
          .eq('user_id', user.id)
          .eq('period', period)
          .eq('is_enabled', true)
          .order('step_order', ascending: true);

      // Get today's completed steps.
      final savedCompletions = await supabase
          .from('routine_step_completions')
          .select('step_name')
          .eq('user_id', user.id)
          .eq('period', period)
          .eq('routine_date', today);

      if (!mounted || selectedPeriod != period) return;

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
      if (!mounted || selectedPeriod != period) return;

      setState(() {
        isLoading = false;
        errorMessage = error.message;
      });
    } catch (error) {
      debugPrint('Routine Details Error: $error');

      if (!mounted || selectedPeriod != period) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load routine details.';
      });
    }
  }

  // Mark or unmark a completed skincare step.
  Future<void> toggleStep(String stepName) async {
    if (isSaving) return;

    final user = supabase.auth.currentUser;

    if (user == null) {
      showMessage('Please log in first.');
      return;
    }

    final period = selectedPeriod;
    final date = today;
    final wasCompleted = completedSteps.contains(stepName);

    setState(() {
      isSaving = true;
    });

    try {
      if (wasCompleted) {
        // Undo completion.
        await supabase
            .from('routine_step_completions')
            .delete()
            .eq('user_id', user.id)
            .eq('routine_date', date)
            .eq('period', period)
            .eq('step_name', stepName);
      } else {
        // Save completion.
        await supabase
            .from('routine_step_completions')
            .upsert({
          'user_id': user.id,
          'routine_date': date,
          'period': period,
          'step_name': stepName,
        });
      }

      if (!mounted || selectedPeriod != period) return;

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
      debugPrint('Completion Error: $error');

      if (mounted) {
        showMessage('Unable to save your progress.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // Morning / Evening selector.
  Widget periodSelector() {
    return Row(
      children: [
        Expanded(
          child: SkinButton(
            'Morning',
            outlined: selectedPeriod != 'Morning',
            onTap: () => changePeriod('Morning'),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: SkinButton(
            'Evening',
            outlined: selectedPeriod != 'Evening',
            onTap: () => changePeriod('Evening'),
          ),
        ),
      ],
    );
  }

  // Individual routine step.
  Widget stepCard(int index) {
    final step = steps[index];
    final stepName = step['step_name'] as String;
    final isCompleted = completedSteps.contains(stepName);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SkinCard(
        color: isCompleted
            ? AppColors.mist
            : AppColors.paper,
        child: Row(
          children: [
            // Step number
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.sand,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: AppTextStyles.label(13),
              ),
            ),

            const SizedBox(width: 12),

            // Step name and details navigation
            Expanded(
              child: InkWell(
                onTap: () => goTo(30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stepName,
                      style: AppTextStyles.body(15).copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      isCompleted
                          ? 'Completed today'
                          : 'View step details',
                      style: AppTextStyles.muted(12),
                    ),
                  ],
                ),
              ),
            ),

            // Completion button
            IconButton(
              tooltip: isCompleted
                  ? 'Mark incomplete'
                  : 'Mark completed',
              onPressed: isSaving
                  ? null
                  : () => toggleStep(stepName),
              icon: Icon(
                isCompleted
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                size: 27,
                color: AppColors.forest,
              ),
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
          'Routine Details',
          style: AppTextStyles.body(14),
        ),
        actions: [
          IconButton(
            tooltip: 'Customize routine',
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
            child: RefreshIndicator(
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
                    'Every step\nmatters.',
                    style: AppTextStyles.display(35),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'Your personalized skincare ritual.',
                    style: AppTextStyles.muted(13),
                  ),

                  const SizedBox(height: 28),

                  // Switch between routines.
                  periodSelector(),

                  const SizedBox(height: 24),

                  // Progress overview.
                  SkinCard(
                    color: AppColors.mist,
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${selectedPeriod.toUpperCase()} RITUAL',
                          style: AppTextStyles.label(11),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          '$completed of $total steps',
                          style: AppTextStyles.display(28),
                        ),

                        const SizedBox(height: 16),

                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: AppColors.sand,
                          color: AppColors.forest,
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  Text(
                    'YOUR ROUTINE STEPS',
                    style: AppTextStyles.label(12),
                  ),

                  const SizedBox(height: 16),

                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.forest,
                        ),
                      ),
                    )
                  else if (errorMessage != null) ...[
                    SkinNotice(errorMessage!),

                    const SizedBox(height: 15),

                    SkinButton(
                      'Try again',
                      onTap: loadRoutine,
                    ),
                  ]
                  else if (steps.isEmpty) ...[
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
                              'No routine steps yet',
                              style: AppTextStyles.display(24),
                            ),

                            const SizedBox(height: 12),

                            Text(
                              'Create your routine to begin '
                                  'tracking daily skincare.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.muted(13),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      SkinButton(
                        'Set up routine',
                        onTap: () => goTo(
                          selectedPeriod == 'Morning' ? 27 : 28,
                        ),
                      ),
                    ]
                    else ...[
                        ...List.generate(
                          steps.length,
                          stepCard,
                        ),

                        const SizedBox(height: 18),

                        if (total > 0 && completed == total)
                          SkinCard(
                            color: AppColors.mist,
                            onTap: () => goTo(31),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.forest,
                                  size: 36,
                                ),

                                const SizedBox(height: 10),

                                Text(
                                  'Routine complete!',
                                  style: AppTextStyles.display(24),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 18),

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
