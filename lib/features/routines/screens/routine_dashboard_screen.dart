
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class RoutineDashboardScreen extends StatefulWidget {
  const RoutineDashboardScreen({super.key});

  @override
  State<RoutineDashboardScreen> createState() =>
      _RoutineDashboardScreenState();
}

class _RoutineDashboardScreenState
    extends State<RoutineDashboardScreen> {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;

  int morningTotal = 0;
  int morningCompleted = 0;

  int eveningTotal = 0;
  int eveningCompleted = 0;

  @override
  void initState() {
    super.initState();
    loadRoutines();
  }

  String get today {
    final date = DateTime.now();

    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Load routine steps and today's completions.
  Future<void> loadRoutines() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Please log in to view your routines.';
      });

      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // Fetch the user's enabled routine steps.
      final steps = await supabase
          .from('user_routine_steps')
          .select('period, step_name')
          .eq('user_id', user.id)
          .eq('is_enabled', true);

      // Fetch completed steps for today.
      final completions = await supabase
          .from('routine_step_completions')
          .select('period, step_name')
          .eq('user_id', user.id)
          .eq('routine_date', today);

      if (!mounted) return;

      // Store enabled step names separately by period.
      final morningSteps = <String>{};
      final eveningSteps = <String>{};

      for (final step in steps) {
        final name = step['step_name'] as String;
        final period = step['period'] as String;

        if (period == 'Morning') {
          morningSteps.add(name);
        } else if (period == 'Evening') {
          eveningSteps.add(name);
        }
      }

      // Count only completions for enabled steps.
      final completedMorningSteps = <String>{};
      final completedEveningSteps = <String>{};

      for (final completion in completions) {
        final name = completion['step_name'] as String;
        final period = completion['period'] as String;

        if (period == 'Morning' &&
            morningSteps.contains(name)) {
          completedMorningSteps.add(name);
        }

        if (period == 'Evening' &&
            eveningSteps.contains(name)) {
          completedEveningSteps.add(name);
        }
      }

      setState(() {
        morningTotal = morningSteps.length;
        morningCompleted = completedMorningSteps.length;

        eveningTotal = eveningSteps.length;
        eveningCompleted = completedEveningSteps.length;

        isLoading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = error.message;
      });
    } catch (error) {
      debugPrint('Routine loading error: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load your routines.';
      });
    }
  }

  void goTo(int screenId, {bool replace = false}) {
    AppRouter.go(context, screenId, replace: replace);
  }

  // Original spacing helper.
  Widget spacer([double height = 16]) {
    return SizedBox(height: height);
  }

  // Original text helpers.
  Widget title(String text, [double size = 33]) {
    return Text(
      text,
      style: AppTextStyles.display(size),
    );
  }

  Widget copy(String text, {double size = 13}) {
    return Text(
      text,
      style: AppTextStyles.muted(size),
    );
  }

  // Original heading layout.
  Widget featureHeader(
      String heading,
      String subtitle,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SKINSYNC  /  YOUR SKIN STUDIO',
          style: AppTextStyles.label(10),
        ),

        spacer(14),

        title(heading, 35),

        spacer(8),

        copy(subtitle),

        spacer(25),
      ],
    );
  }

  // Original feature card layout.
  Widget infoCard(
      String eyebrow,
      String heading,
      String subtitle,
      ) {
    return SkinCard(
      color: AppColors.mist,
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        height: 139,
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              child: Icon(
                Icons.spa_outlined,
                color: AppColors.sage.withValues(
                  alpha: 0.6,
                ),
                size: 72,
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  eyebrow,
                  style: AppTextStyles.label(10),
                ),

                spacer(11),

                title(heading, 27),

                spacer(6),

                SizedBox(
                  width: 235,
                  child: copy(
                    subtitle,
                    size: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Original routine navigation row.
  Widget routineItem(
      String heading,
      String subtitle,
      IconData icon,
      int screenId,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkinItem(
        title: heading,
        detail: subtitle,
        icon: icon,
        onTap: () => goTo(screenId),
      ),
    );
  }

  // Show completion progress using actual data.
  String routineDescription(
      int completed,
      int total,
      String originalDescription,
      ) {
    if (total == 0) {
      return originalDescription;
    }

    return '$completed of $total steps completed today';
  }

  // Navigation button.
  Widget navItem(
      IconData icon,
      String label,
      int screenId,
      ) {
    final selected = screenId == 26;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        if (!selected) {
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

            spacer(3),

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

  // Original five-item bottom navigation.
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

      appBar: AppBar(
        backgroundColor: AppColors.cream,
        centerTitle: true,
        title: const Text('Routine Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh,
              color: AppColors.forest,
            ),
            onPressed: loadRoutines,
          ),
        ],
      ),

      bottomNavigationBar: buildBottomNav(),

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
              onRefresh: loadRoutines,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  24, 22, 24, 38,
                ),
                children: [
                  // Exact original page heading.
                  featureHeader(
                    'Your daily ritual',
                    'Find a gentle moment for yourself.',
                  ),

                  // Original feature card.
                  infoCard(
                    'MORNING / EVENING',
                    'A simpler ritual',
                    'Support your skin every day',
                  ),

                  spacer(15),

                  // Morning routine.
                  routineItem(
                    'Morning routine',
                    routineDescription(
                      morningCompleted,
                      morningTotal,
                      'Five little moments of care',
                    ),
                    Icons.wb_sunny_outlined,
                    27,
                  ),

                  // Evening routine.
                  routineItem(
                    'Evening routine',
                    routineDescription(
                      eveningCompleted,
                      eveningTotal,
                      'Time to unwind and restore',
                    ),
                    Icons.nights_stay_outlined,
                    28,
                  ),

                  // Routine calendar.
                  routineItem(
                    'Routine calendar',
                    'View your consistency',
                    Icons.calendar_month_outlined,
                    32,
                  ),

                  // Customize routine.
                  routineItem(
                    'Customize routine',
                    'Adapt to your preferences',
                    Icons.tune,
                    33,
                  ),

                  // Show database errors clearly.
                  if (errorMessage != null) ...[
                    spacer(12),

                    SkinNotice(errorMessage!),

                    spacer(12),

                    SkinButton(
                      'Try again',
                      onTap: loadRoutines,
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
