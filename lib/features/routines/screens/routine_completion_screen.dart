
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class RoutineCompletionScreen extends StatefulWidget {
  const RoutineCompletionScreen({
    super.key,
    this.period = 'Morning',
  });

  // Which routine was completed?
  final String period;

  @override
  State<RoutineCompletionScreen> createState() =>
      _RoutineCompletionScreenState();
}

class _RoutineCompletionScreenState
    extends State<RoutineCompletionScreen> {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;

  int totalSteps = 0;
  int completedSteps = 0;

  @override
  void initState() {
    super.initState();
    loadCompletion();
  }

  // Current day in local calendar format.
  String get today {
    final now = DateTime.now();

    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  String get period =>
      widget.period == 'Evening' ? 'Evening' : 'Morning';

  bool get isComplete =>
      totalSteps > 0 && completedSteps == totalSteps;

  // Load actual completion information from Supabase.
  Future<void> loadCompletion() async {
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
      // Fetch the user's enabled routine steps.
      final steps = await supabase
          .from('user_routine_steps')
          .select('step_name')
          .eq('user_id', user.id)
          .eq('period', period)
          .eq('is_enabled', true);

      // Fetch today's saved completions.
      final completions = await supabase
          .from('routine_step_completions')
          .select('step_name')
          .eq('user_id', user.id)
          .eq('period', period)
          .eq('routine_date', today);

      if (!mounted) return;

      final activeNames = steps
          .map((row) => row['step_name'] as String)
          .toSet();

      final completedNames = completions
          .map((row) => row['step_name'] as String)
          .where(activeNames.contains)
          .toSet();

      setState(() {
        totalSteps = activeNames.length;
        completedSteps = completedNames.length;
        isLoading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.message;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('Routine completion error: $error');

      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load routine progress.';
        isLoading = false;
      });
    }
  }

  void goTo(int id, {bool replace = false}) {
    AppRouter.go(context, id, replace: replace);
  }

  Widget spacer([double height = 16]) {
    return SizedBox(height: height);
  }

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

  // Original SkinSync bottom navigation.
  Widget navItem(
      IconData icon,
      String label,
      int route,
      ) {
    final selected = route == 26;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        if (!selected) {
          goTo(route, replace: true);
        } else {
          goTo(26, replace: true);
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
              ),
            ),
          ],
        ),
      ),
    );
  }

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
            navItem(
              Icons.person_outline,
              'Profile',
              10,
            ),
          ],
        ),
      ),
    );
  }

  // Original completion artwork.
  Widget completionArtwork() {
    return const BotanicalArt(
      height: 290,
      label: 'Ritual complete ❧',
      tint: AppColors.mist,
    );
  }

  // Original ID 31 success layout.
  List<Widget> successBody() {
    return [
      spacer(36),

      completionArtwork(),

      spacer(22),

      title('Beautifully done.', 35),

      spacer(10),

      copy(
        'Consistency is the real glow. '
            'Take pride in showing up for your skin.',
      ),

      spacer(18),

      // Real saved completion summary.
      SkinCard(
        color: AppColors.mist,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${period.toUpperCase()} RITUAL',
              style: AppTextStyles.label(11),
            ),

            spacer(11),

            title('$completedSteps of $totalSteps', 27),

            spacer(8),

            copy('All steps completed today.'),

            spacer(12),

            const LinearProgressIndicator(
              value: 1,
              color: AppColors.forest,
              backgroundColor: AppColors.sand,
            ),
          ],
        ),
      ),

      spacer(29),

      SkinButton(
        'Back to routines',
        onTap: () => goTo(26, replace: true),
      ),
    ];
  }

  // Display when the routine is not yet complete.
  List<Widget> incompleteBody() {
    return [
      spacer(36),

      const BotanicalArt(
        height: 230,
        label: 'Your skincare journey',
        tint: AppColors.mist,
      ),

      spacer(22),

      title(
        totalSteps == 0
            ? 'Begin your ritual.'
            : 'Almost there.',
        35,
      ),

      spacer(10),

      copy(
        totalSteps == 0
            ? 'Your $period routine has not been set up yet.'
            : 'You have completed $completedSteps of '
            '$totalSteps steps in your $period routine.',
      ),

      spacer(20),

      SkinCard(
        color: AppColors.mist,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${period.toUpperCase()} PROGRESS',
              style: AppTextStyles.label(11),
            ),

            spacer(12),

            title('$completedSteps of $totalSteps', 27),

            spacer(13),

            LinearProgressIndicator(
              value: totalSteps == 0
                  ? 0
                  : completedSteps / totalSteps,
              backgroundColor: AppColors.sand,
              color: AppColors.forest,
            ),
          ],
        ),
      ),

      spacer(25),

      SkinButton(
        totalSteps == 0
            ? 'Set up routine'
            : 'Continue routine',
        onTap: () => goTo(
          period == 'Morning' ? 27 : 28,
        ),
      ),

      spacer(12),

      SkinButton(
        'Back to routines',
        outlined: true,
        onTap: () => goTo(26),
      ),
    ];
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
          'Routine Completion',
          style: AppTextStyles.body(14),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh progress',
            onPressed: loadCompletion,
            icon: const Icon(
              Icons.refresh,
              color: AppColors.forest,
            ),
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
              onRefresh: loadCompletion,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  24, 22, 24, 38,
                ),
                children: errorMessage != null
                    ? [
                  spacer(50),
                  SkinNotice(errorMessage!),
                  spacer(20),
                  SkinButton(
                    'Try again',
                    onTap: loadCompletion,
                  ),
                  spacer(12),
                  SkinButton(
                    'Back to routines',
                    outlined: true,
                    onTap: () => goTo(26),
                  ),
                ]
                    : isComplete
                    ? successBody()
                    : incompleteBody(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
