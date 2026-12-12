import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState
    extends State<HomeDashboardScreen>
    with WidgetsBindingObserver {
  final SupabaseClient supabase = Supabase.instance.client;

  Timer? refreshTimer;

  bool loading = true;
  bool refreshing = false;
  bool completionsAvailable = false;

  String userName = 'SkinSync User';
  String? skinType;
  String? latestInsight;
  String? assessmentStatus;
  DateTime? assessmentDate;

  int? skinScore;
  DateTime? skinScoreDate;

  List<Map<String, dynamic>> morningSteps = [];
  List<Map<String, dynamic>> eveningSteps = [];

  Set<String> completedMorning = {};
  Set<String> completedEvening = {};
  Set<String> savingSteps = {};

  List<String> loadingErrors = [];
  String loadedDate = '';

  // =====================================================
  // LIFECYCLE
  // =====================================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    loadHome();

    refreshTimer = Timer.periodic(
      const Duration(seconds: 75),
          (_) {
        if (mounted) loadHome();
      },
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      loadHome();
    }
  }

  // =====================================================
  // DATE HELPERS
  // =====================================================

  String get today {
    final now = DateTime.now();

    return '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  String get greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get formattedDate {
    final now = DateTime.now();

    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday'
    ];

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December'
    ];

    return '${weekdays[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]}';
  }

  String get firstName {
    final clean = userName.trim();

    if (clean.isEmpty) return 'there';

    return clean.split(RegExp(r'\s+')).first;
  }

  DateTime? parseDate(dynamic value) {
    if (value == null) return null;

    return DateTime.tryParse(
      value.toString(),
    )?.toLocal();
  }

  String displayDate(DateTime? value) {
    if (value == null) return 'Not recorded';

    return '${value.day}/${value.month}/${value.year}';
  }

  int countCompleted(
      List<Map<String, dynamic>> steps,
      Set<String> completed,
      ) {
    return steps.where((step) {
      return completed.contains(step['step_name']);
    }).length;
  }

  int get morningDone =>
      countCompleted(morningSteps, completedMorning);

  int get eveningDone =>
      countCompleted(eveningSteps, completedEvening);

  int get totalSteps =>
      morningSteps.length + eveningSteps.length;

  int get totalCompleted => morningDone + eveningDone;

  double get dailyProgress {
    if (totalSteps == 0 || !completionsAvailable) {
      return 0;
    }

    return totalCompleted / totalSteps;
  }

  String? get skinTypeLabel {
    if (skinType == null || skinType!.trim().isEmpty) {
      return null;
    }

    return skinType;
  }

  // =====================================================
  // SUPABASE DATA LOADING
  // =====================================================

  Future<void> loadHome() async {
    if (refreshing) return;

    final user = supabase.auth.currentUser;

    if (user == null) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            AppRouter.go(context, 4, replace: true);
          }
        });
      }
      return;
    }

    refreshing = true;

    final errors = <String>[];

    String name = 'SkinSync User';
    String? type;
    int? score;
    DateTime? scoreDate;

    String? insight;
    String? status;
    DateTime? assessmentTime;

    List<Map<String, dynamic>> morning = [];
    List<Map<String, dynamic>> evening = [];

    Set<String> morningChecked = {};
    Set<String> eveningChecked = {};

    bool completionLoaded = false;
    final dateForRequest = today;

    final metadataName = user.userMetadata?['full_name'];

    if (metadataName is String &&
        metadataName.trim().isNotEmpty) {
      name = metadataName.trim();
    }

    try {
      // -----------------------------------------------
      // PROFILE
      // -----------------------------------------------

      try {
        final profile = await supabase
            .from('profiles')
            .select('full_name,skin_type')
            .eq('id', user.id)
            .maybeSingle();

        if (profile != null) {
          final savedName = profile['full_name'];

          if (savedName is String &&
              savedName.trim().isNotEmpty) {
            name = savedName.trim();
          }

          final savedType = profile['skin_type'];

          if (savedType is String &&
              savedType.trim().isNotEmpty) {
            type = savedType.trim();
          }
        }
      } catch (error) {
        debugPrint('Home profile: $error');
        errors.add('Profile information is unavailable.');
      }

      // -----------------------------------------------
      // LATEST SAVED AI SKIN SCORE
      // -----------------------------------------------

      try {
        final result = await supabase
            .from('ai_assessments')
            .select('report,completed_at,created_at')
            .eq('user_id', user.id)
            .eq('status', 'completed')
            .not('report->>ai_skin_score', 'is', null)
            .order('completed_at', ascending: false, nullsFirst: false)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        final report = result?['report'];
        final rawScore = report is Map ? report['ai_skin_score'] : null;

        if (rawScore is num &&
            rawScore >= 0 &&
            rawScore <= 100 &&
            rawScore == rawScore.round()) {
          score = rawScore.toInt();
          scoreDate = parseDate(
            result?['completed_at'] ?? result?['created_at'],
          );
        }
      } catch (error) {
        debugPrint('Home score: $error');
        errors.add('Skin score is unavailable.');
      }

      // -----------------------------------------------
      // LATEST COMPLETED AI ASSESSMENT
      // -----------------------------------------------

      try {
        final result = await supabase
            .from('ai_assessments')
            .select('status,report,created_at')
            .eq('user_id', user.id)
            .eq('status', 'completed')
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (result != null) {
          status = result['status']?.toString();
          assessmentTime = parseDate(result['created_at']);

          final report = result['report'];

          if (report is Map) {
            for (final key in [
              'summary',
              'overview',
              'skin_summary',
            ]) {
              final value = report[key];

              if (value is String &&
                  value.trim().isNotEmpty) {
                insight = value.trim();
                break;
              }
            }
          }
        }
      } catch (error) {
        debugPrint('Home assessment: $error');
        errors.add('Latest skin analysis is unavailable.');
      }

      // -----------------------------------------------
      // PERSONALIZED ROUTINE
      // -----------------------------------------------

      try {
        final results = await supabase
            .from('user_routine_steps')
            .select(
          'id,period,step_name,step_order,is_enabled',
        )
            .eq('user_id', user.id)
            .eq('is_enabled', true)
            .order('step_order');

        for (final item in results) {
          final name = item['step_name'];

          if (name is! String || name.trim().isEmpty) {
            continue;
          }

          if (item['period'] == 'Morning') {
            morning.add(Map<String, dynamic>.from(item));
          } else if (item['period'] == 'Evening') {
            evening.add(Map<String, dynamic>.from(item));
          }
        }
      } catch (error) {
        debugPrint('Home routine: $error');
        errors.add('Your routine could not be loaded.');
      }

      // -----------------------------------------------
      // TODAY'S COMPLETIONS
      // -----------------------------------------------

      try {
        final results = await supabase
            .from('routine_step_completions')
            .select('period,step_name')
            .eq('user_id', user.id)
            .eq('routine_date', dateForRequest);

        for (final item in results) {
          final name = item['step_name'];

          if (name is! String) continue;

          if (item['period'] == 'Morning') {
            morningChecked.add(name);
          } else if (item['period'] == 'Evening') {
            eveningChecked.add(name);
          }
        }

        completionLoaded = true;
      } catch (error) {
        debugPrint('Home completions: $error');
        errors.add('Daily routine tracking is unavailable.');
      }

      if (!mounted) return;

      setState(() {
        userName = name;
        skinType = type;

        skinScore = score;
        skinScoreDate = scoreDate;

        latestInsight = insight;
        assessmentStatus = status;
        assessmentDate = assessmentTime;

        morningSteps = morning;
        eveningSteps = evening;

        completedMorning = morningChecked;
        completedEvening = eveningChecked;

        completionsAvailable = completionLoaded;
        loadedDate = dateForRequest;

        loadingErrors = errors;
        loading = false;
      });
    } finally {
      refreshing = false;
    }
  }

  // =====================================================
  // SAVE ROUTINE COMPLETION
  // =====================================================

  Future<void> toggleMorningStep(
      Map<String, dynamic> step,
      ) async {
    final user = supabase.auth.currentUser;

    if (user == null || !completionsAvailable) return;

    if (loadedDate != today) {
      await loadHome();
      return;
    }

    final name = step['step_name']?.toString() ?? '';

    if (name.isEmpty || savingSteps.contains(name)) {
      return;
    }

    final alreadyDone = completedMorning.contains(name);

    setState(() {
      savingSteps.add(name);
    });

    try {
      if (alreadyDone) {
        await supabase
            .from('routine_step_completions')
            .delete()
            .eq('user_id', user.id)
            .eq('routine_date', today)
            .eq('period', 'Morning')
            .eq('step_name', name);
      } else {
        await supabase
            .from('routine_step_completions')
            .insert({
          'user_id': user.id,
          'routine_date': today,
          'period': 'Morning',
          'step_name': name,
        });
      }

      if (!mounted) return;

      setState(() {
        if (alreadyDone) {
          completedMorning.remove(name);
        } else {
          completedMorning.add(name);
        }
      });

      await loadHome();
    } catch (error) {
      debugPrint('Routine update: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save this step. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          savingSteps.remove(name);
        });
      }
    }
  }

  // =====================================================
  // NAVIGATION
  // =====================================================

  Future<void> openScreen(
      int route, {
        bool replace = false,
      }) async {
    if (replace) {
      AppRouter.go(context, route, replace: true);
      return;
    }

    await Navigator.of(context)
        .pushNamed('/screen/$route');

    if (mounted) {
      await loadHome();
    }
  }

  // =====================================================
  // TYPOGRAPHY
  // =====================================================

  TextStyle editorial(
      double size, {
        Color color = AppColors.forest,
        FontWeight weight = FontWeight.normal,
      }) {
    return TextStyle(
      fontFamily: 'serif',
      fontSize: size,
      height: 1.08,
      color: color,
      fontWeight: weight,
    );
  }

  TextStyle label(
      double size, {
        Color color = AppColors.forest,
        FontWeight weight = FontWeight.w600,
      }) {
    return TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: 0.4,
    );
  }

  // =====================================================
  // HOME HEADER
  // =====================================================

  Widget buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.spa_outlined,
                color: AppColors.paper,
                size: 23,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                'SKINSYNC  /  YOUR SKIN STUDIO',
                style: label(
                  10,
                  color: AppColors.sage,
                  weight: FontWeight.bold,
                ),
              ),
            ),

            InkWell(
              onTap: () => openScreen(13),
              borderRadius: BorderRadius.circular(50),
              child: Container(
                width: 41,
                height: 41,
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.forest,
                  size: 22,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 30),

        Text(
          formattedDate.toUpperCase(),
          style: label(
            11,
            color: AppColors.sage,
          ),
        ),

        const SizedBox(height: 12),

        Text(
          'Care looks\nbeautiful on you.',
          style: editorial(42),
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Text(
                '$greeting, $firstName.',
                style: label(
                  14,
                  color: AppColors.plum,
                  weight: FontWeight.w400,
                ),
              ),
            ),

            const Icon(
              Icons.auto_awesome_outlined,
              color: AppColors.forest,
              size: 21,
            ),
          ],
        ),
      ],
    );
  }

  // =====================================================
  // HERO: TODAY'S CARE
  // =====================================================

  Widget heroProgress() {
    final progress = dailyProgress;

    final hasSteps =
        totalSteps > 0 && completionsAvailable;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(27),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -85,
            right: -75,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.paper.withValues(
                    alpha: 0.11,
                  ),
                  width: 34,
                ),
              ),
            ),
          ),

          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.sage.withValues(
                  alpha: 0.14,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TODAY'S CARE",
                  style: label(
                    10,
                    color: AppColors.paper,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'One gentle step\nat a time.',
                  style: editorial(
                    31,
                    color: AppColors.paper,
                  ),
                ),

                const SizedBox(height: 26),

                Row(
                  children: [
                    SizedBox(
                      width: 97,
                      height: 97,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 91,
                            height: 91,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 7,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                              AppColors.sage.withValues(
                                alpha: .35,
                              ),
                              color: AppColors.paper,
                            ),
                          ),

                          Text(
                            hasSteps
                                ? '${(progress * 100).round()}%'
                                : '—',
                            style: editorial(
                              27,
                              color: AppColors.paper,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 18),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasSteps
                                ? '$totalCompleted of $totalSteps steps'
                                : 'Your ritual awaits',
                            style: label(
                              17,
                              color: AppColors.paper,
                            ),
                          ),

                          const SizedBox(height: 7),

                          Text(
                            hasSteps
                                ? 'Your daily skincare progress is saved.'
                                : 'Set up your personal skincare routine.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: AppColors.paper
                                  .withValues(alpha: .76),
                            ),
                          ),

                          const SizedBox(height: 11),

                          InkWell(
                            onTap: () => openScreen(26),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View your routine',
                                  style: label(
                                    11,
                                    color: AppColors.paper,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.arrow_forward,
                                  size: 15,
                                  color: AppColors.paper,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                Container(
                  height: 1,
                  color: AppColors.paper.withValues(
                    alpha: .20,
                  ),
                ),

                const SizedBox(height: 17),

                Row(
                  children: [
                    Expanded(
                      child: heroPeriod(
                        icon: Icons.wb_sunny_outlined,
                        title: 'MORNING',
                        value: completionsAvailable
                            ? '$morningDone/${morningSteps.length}'
                            : '—',
                        route: 27,
                      ),
                    ),

                    Container(
                      width: 1,
                      height: 33,
                      color: AppColors.paper
                          .withValues(alpha: .25),
                    ),

                    Expanded(
                      child: heroPeriod(
                        icon: Icons.nightlight_outlined,
                        title: 'EVENING',
                        value: completionsAvailable
                            ? '$eveningDone/${eveningSteps.length}'
                            : '—',
                        route: 28,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget heroPeriod({
    required IconData icon,
    required String title,
    required String value,
    required int route,
  }) {
    return InkWell(
      onTap: () => openScreen(route),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 7,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppColors.paper,
              size: 20,
            ),

            const SizedBox(width: 9),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: label(
                      9,
                      color: AppColors.paper
                          .withValues(alpha: .75),
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    value,
                    style: label(
                      17,
                      color: AppColors.paper,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // SECTION HEADER
  // =====================================================

  Widget sectionHeader(
      String title, {
        String? action,
        VoidCallback? onTap,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: editorial(27),
          ),
        ),

        if (action != null)
          InkWell(
            onTap: onTap,
            child: Row(
              children: [
                Text(
                  action,
                  style: label(
                    11,
                    color: AppColors.sage,
                  ),
                ),

                const SizedBox(width: 3),

                const Icon(
                  Icons.arrow_outward_rounded,
                  size: 15,
                  color: AppColors.sage,
                ),
              ],
            ),
          ),
      ],
    );
  }

  // =====================================================
  // SKIN SNAPSHOT
  // =====================================================

  Widget skinSnapshot() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader(
          'Your skin, today',
          action: 'History',
          onTap: () => openScreen(25),
        ),

        const SizedBox(height: 15),

        Row(
          children: [
            Expanded(
              child: snapshotTile(
                icon: Icons.auto_awesome_outlined,
                labelText: 'AI SKIN SCORE',
                value: skinScore == null
                    ? '—'
                    : '$skinScore/100',
                detail: skinScore == null
                    ? 'No AI estimate yet'
                    : 'Comfort estimate · ${displayDate(skinScoreDate)}',
                background: AppColors.paper,
                onTap: () => openScreen(25),
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: snapshotTile(
                icon: Icons.water_drop_outlined,
                labelText: 'SKIN TYPE',
                value: skinTypeLabel ?? 'Not set',
                detail: 'Your saved profile',
                background: AppColors.mist,
                onTap: () => openScreen(24),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget snapshotTile({
    required IconData icon,
    required String labelText,
    required String value,
    required String detail,
    required Color background,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(23),
      child: Container(
        height: 166,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(23),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 24,
              color: AppColors.forest,
            ),

            const Spacer(),

            Text(
              labelText,
              style: label(
                10,
                color: AppColors.sage,
              ),
            ),

            const SizedBox(height: 5),

            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: editorial(29),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              detail,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.plum,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // MORNING ROUTINE TIMELINE
  // =====================================================

  Widget morningRoutineSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader(
          'Your morning edit',
          action: 'See all',
          onTap: () => openScreen(27),
        ),

        const SizedBox(height: 7),

        Text(
          morningSteps.isEmpty
              ? 'Create a personalized morning routine.'
              : completionsAvailable
              ? '$morningDone of ${morningSteps.length} steps completed today'
              : 'Completion status unavailable',
          style: const TextStyle(
            color: AppColors.plum,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(24),
          ),
          child: morningSteps.isEmpty
              ? emptyRoutine()
              : Column(
            children: [
              for (int i = 0;
              i < morningSteps.length && i < 4;
              i++) ...[
                morningTimelineItem(
                  morningSteps[i],
                  i,
                ),

                if (i < morningSteps.length - 1 &&
                    i < 3)
                  Divider(
                    color: AppColors.sand,
                    height: 1,
                  ),
              ],

              if (morningSteps.length > 4)
                TextButton(
                  onPressed: () => openScreen(27),
                  child: Text(
                    'VIEW ALL ${morningSteps.length} STEPS',
                    style: label(
                      11,
                      color: AppColors.forest,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget emptyRoutine() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 23,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.spa_outlined,
            color: AppColors.sage,
            size: 32,
          ),

          const SizedBox(height: 12),

          Text(
            'Your routine starts here',
            style: editorial(23),
          ),

          const SizedBox(height: 8),

          Text(
            'Add your skincare steps to start tracking your mornings.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.plum,
            ),
          ),

          const SizedBox(height: 15),

          TextButton.icon(
            onPressed: () => openScreen(33),
            icon: const Icon(
              Icons.add,
              color: AppColors.forest,
            ),
            label: Text(
              'Customize routine',
              style: label(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget morningTimelineItem(
      Map<String, dynamic> step,
      int index,
      ) {
    final name = step['step_name']?.toString() ?? '';

    final done = completedMorning.contains(name);
    final saving = savingSteps.contains(name);

    return InkWell(
      onTap: saving || !completionsAvailable
          ? null
          : () => toggleMorningStep(step),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 17,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done
                    ? AppColors.forest
                    : AppColors.cream,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: editorial(
                  18,
                  color: done
                      ? AppColors.paper
                      : AppColors.forest,
                ),
              ),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: done
                          ? AppColors.sage
                          : AppColors.ink,
                      decoration: done
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    !completionsAvailable
                        ? 'Tracking unavailable'
                        : done
                        ? 'Completed today'
                        : 'Tap to mark complete',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.plum,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 9),

            if (saving)
              const SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.forest,
                ),
              )
            else
              Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: done
                    ? AppColors.forest
                    : AppColors.sage,
                size: 27,
              ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // LATEST SKIN INSIGHT
  // =====================================================

  Widget latestAnalysis() {
    final hasAnalysis = assessmentStatus == 'completed';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader(
          'A note on your skin',
          action: 'Analyze',
          onTap: () => openScreen(16),
        ),

        const SizedBox(height: 15),

        InkWell(
          onTap: () => openScreen(
            hasAnalysis ? 25 : 16,
          ),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: AppColors.mist,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      color: AppColors.forest,
                      size: 21,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        hasAnalysis
                            ? 'LATEST SKIN REFLECTION'
                            : 'YOUR FIRST SKIN REFLECTION',
                        style: label(
                          10,
                          color: AppColors.sage,
                        ),
                      ),
                    ),

                    const Icon(
                      Icons.arrow_outward_rounded,
                      color: AppColors.forest,
                      size: 19,
                    ),
                  ],
                ),

                const SizedBox(height: 17),

                Text(
                  hasAnalysis
                      ? 'Understanding your skin.'
                      : 'Get to know your skin.',
                  style: editorial(27),
                ),

                const SizedBox(height: 11),

                Text(
                  hasAnalysis
                      ? (latestInsight ??
                      'Your latest assessment is saved. Open your analysis history to review it.')
                      : 'Complete an AI-assisted skin check to discover personalized skincare observations.',
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: AppColors.plum,
                  ),
                ),

                const SizedBox(height: 19),

                Container(
                  height: 1,
                  color: AppColors.sage.withValues(
                    alpha: .23,
                  ),
                ),

                const SizedBox(height: 13),

                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: AppColors.sage,
                    ),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        hasAnalysis
                            ? 'Saved ${displayDate(assessmentDate)}'
                            : 'No completed assessment yet',
                        style: label(
                          11,
                          color: AppColors.sage,
                          weight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          'AI-generated observations are not a medical diagnosis.',
          style: TextStyle(
            color: AppColors.plum,
            fontSize: 10,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // QUICK ACCESS
  // =====================================================

  Widget quickAccess() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader('Your little corner'),

        const SizedBox(height: 15),

        Row(
          children: [
            Expanded(
              child: quickAction(
                icon: Icons.photo_library_outlined,
                name: 'Progress\ngallery',
                route: 50,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: quickAction(
                icon: Icons.edit_note_outlined,
                name: 'Skincare\njournal',
                route: 53,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: quickAction(
                icon: Icons.shopping_bag_outlined,
                name: 'Explore\nproducts',
                route: 34,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget quickAction({
    required IconData icon,
    required String name,
    required int route,
  }) {
    return InkWell(
      onTap: () => openScreen(route),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 118,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: AppColors.forest,
              size: 25,
            ),

            const Spacer(),

            Text(
              name,
              style: label(
                12,
                color: AppColors.forest,
              ).copyWith(height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // DATA ERROR MESSAGE
  // =====================================================

  Widget dataNotice() {
    if (loadingErrors.isEmpty) {
      return const SizedBox.shrink();
    }

    return InkWell(
      onTap: loadHome,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.sand,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              color: AppColors.sage,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                '${loadingErrors.join(' ')} Tap to retry.',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.plum,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // REDESIGNED BOTTOM NAVIGATION
  // =====================================================

  Widget navigationItem({
    required IconData icon,
    required String name,
    required int route,
    bool selected = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: selected
            ? null
            : () => openScreen(
          route,
          replace: true,
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 8,
            horizontal: 2,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.mist
                : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 23,
                color: selected
                    ? AppColors.forest
                    : AppColors.plum,
              ),

              const SizedBox(height: 5),

              Text(
                name,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  color: selected
                      ? AppColors.forest
                      : AppColors.plum,
                  fontWeight: selected
                      ? FontWeight.bold
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget bottomNavigation() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          7, 8, 7, 4,
        ),
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(
            top: BorderSide(
              color: AppColors.sand,
            ),
          ),
        ),
        child: Row(
          children: [
            navigationItem(
              icon: Icons.home_rounded,
              name: 'Home',
              route: 9,
              selected: true,
            ),

            navigationItem(
              icon: Icons.center_focus_strong,
              name: 'Analyze',
              route: 16,
            ),

            navigationItem(
              icon: Icons.spa_outlined,
              name: 'Routine',
              route: 26,
            ),

            navigationItem(
              icon: Icons.shopping_bag_outlined,
              name: 'Products',
              route: 34,
            ),

            navigationItem(
              icon: Icons.person_outline,
              name: 'Profile',
              route: 10,
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // MAIN SCREEN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,

      bottomNavigationBar: bottomNavigation(),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
            ),
            child: loading
                ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.forest,
              ),
            )
                : RefreshIndicator(
              color: AppColors.forest,
              onRefresh: loadHome,
              child: ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                padding:
                const EdgeInsets.fromLTRB(
                  22, 23, 22, 36,
                ),
                children: [
                  buildHeader(),

                  const SizedBox(height: 29),

                  heroProgress(),

                  const SizedBox(height: 31),

                  skinSnapshot(),

                  const SizedBox(height: 34),

                  morningRoutineSection(),

                  const SizedBox(height: 32),

                  latestAnalysis(),

                  const SizedBox(height: 34),

                  quickAccess(),

                  if (loadingErrors.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    dataNotice(),
                  ],

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
