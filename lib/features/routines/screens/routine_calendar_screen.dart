
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class RoutineCalendarScreen extends StatefulWidget {
  const RoutineCalendarScreen({super.key});

  @override
  State<RoutineCalendarScreen> createState() =>
      _RoutineCalendarScreenState();
}

class _RoutineCalendarScreenState
    extends State<RoutineCalendarScreen> {
  final supabase = Supabase.instance.client;

  late DateTime visibleMonth;
  late DateTime selectedDate;

  bool isLoading = true;
  String? errorMessage;
  int requestNumber = 0;

  // Currently enabled steps for each routine.
  final Map<String, Set<String>> activeSteps = {
    'Morning': <String>{},
    'Evening': <String>{},
  };

  // Saved completions: date -> period -> step names.
  Map<String, Map<String, Set<String>>> history = {};

  static const months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  static const weekdays = [
    'M', 'T', 'W', 'T', 'F', 'S', 'S',
  ];

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    visibleMonth = DateTime(now.year, now.month);
    selectedDate = DateTime(now.year, now.month, now.day);

    loadCalendar();
  }

  String dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  String get selectedKey => dateKey(selectedDate);

  int totalFor(String period) {
    return activeSteps[period]?.length ?? 0;
  }

  int completedFor(DateTime day, String period) {
    final enabled = activeSteps[period] ?? <String>{};
    final saved =
        history[dateKey(day)]?[period] ?? <String>{};

    return saved.intersection(enabled).length;
  }

  bool periodComplete(DateTime day, String period) {
    final total = totalFor(period);

    return total > 0 &&
        completedFor(day, period) == total;
  }

  bool hasActivity(DateTime day) {
    return completedFor(day, 'Morning') > 0 ||
        completedFor(day, 'Evening') > 0;
  }

  bool dayComplete(DateTime day) {
    final morningTotal = totalFor('Morning');
    final eveningTotal = totalFor('Evening');

    if (morningTotal == 0 && eveningTotal == 0) {
      return false;
    }

    return (morningTotal == 0 ||
        periodComplete(day, 'Morning')) &&
        (eveningTotal == 0 ||
            periodComplete(day, 'Evening'));
  }

  // Load saved data for the visible calendar month.
  Future<void> loadCalendar() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Please log in to view your calendar.';
      });
      return;
    }

    final request = ++requestNumber;
    final month = visibleMonth;
    final nextMonth =
    DateTime(month.year, month.month + 1);

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // Read each user's enabled routine steps.
      final steps = await supabase
          .from('user_routine_steps')
          .select('period, step_name')
          .eq('user_id', user.id)
          .eq('is_enabled', true);

      // Read saved completions for this month only.
      final records = await supabase
          .from('routine_step_completions')
          .select('routine_date, period, step_name')
          .eq('user_id', user.id)
          .gte('routine_date', dateKey(month))
          .lt('routine_date', dateKey(nextMonth))
          .order('routine_date');

      if (!mounted || request != requestNumber) return;

      final morning = <String>{};
      final evening = <String>{};

      for (final step in steps) {
        final period = step['period'] as String;
        final name = step['step_name'] as String;

        if (period == 'Morning') morning.add(name);
        if (period == 'Evening') evening.add(name);
      }

      final loadedHistory =
      <String, Map<String, Set<String>>>{};

      for (final record in records) {
        final date = record['routine_date'] as String;
        final period = record['period'] as String;
        final name = record['step_name'] as String;

        loadedHistory.putIfAbsent(
          date,
              () => {
            'Morning': <String>{},
            'Evening': <String>{},
          },
        );

        loadedHistory[date]!
            .putIfAbsent(period, () => <String>{})
            .add(name);
      }

      setState(() {
        activeSteps['Morning'] = morning;
        activeSteps['Evening'] = evening;
        history = loadedHistory;
        isLoading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted || request != requestNumber) return;

      setState(() {
        isLoading = false;
        errorMessage = error.message;
      });
    } catch (error) {
      debugPrint('Calendar loading error: $error');

      if (!mounted || request != requestNumber) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Could not load routine history.';
      });
    }
  }

  void changeMonth(int direction) {
    final next = DateTime(
      visibleMonth.year,
      visibleMonth.month + direction,
    );

    setState(() {
      visibleMonth = next;
      selectedDate = DateTime(next.year, next.month, 1);
      history = {};
    });

    loadCalendar();
  }

  void selectDay(DateTime day) {
    setState(() => selectedDate = day);
  }

  void goTo(int id, {bool replace = false}) {
    AppRouter.go(context, id, replace: replace);
  }

  // Original heading style.
  Widget featureHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SKINSYNC  /  YOUR SKIN STUDIO',
          style: AppTextStyles.label(10),
        ),
        const SizedBox(height: 14),
        Text(
          'Your routine calendar',
          style: AppTextStyles.display(35),
        ),
        const SizedBox(height: 8),
        Text(
          'A gentle rhythm, one day at a time.',
          style: AppTextStyles.muted(13),
        ),
        const SizedBox(height: 25),
      ],
    );
  }

  // Single date cell inside the original calendar grid.
  Widget dayCell(DateTime? day) {
    if (day == null) {
      return const SizedBox.shrink();
    }

    final selected = dateKey(day) == selectedKey;
    final today = dateKey(day) == dateKey(DateTime.now());

    final complete = dayComplete(day);
    final activity = hasActivity(day);

    final color = selected
        ? AppColors.forest
        : complete
        ? AppColors.mist
        : activity
        ? AppColors.sand
        : AppColors.paper;

    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => selectDay(day),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(11),
          border: today && !selected
              ? Border.all(color: AppColors.forest)
              : null,
        ),
        child: Text(
          '${day.day}',
          style: AppTextStyles.label(12).copyWith(
            color: selected
                ? AppColors.white
                : AppColors.forest,
          ),
        ),
      ),
    );
  }

  // Original SkinCard-based calendar, now date-correct.
  Widget calendarCard() {
    final first = DateTime(
      visibleMonth.year,
      visibleMonth.month,
    );

    final daysInMonth = DateTime(
      visibleMonth.year,
      visibleMonth.month + 1,
      0,
    ).day;

    // Monday is the first day of the week.
    final offset = first.weekday - 1;
    final cellCount =
        ((offset + daysInMonth + 6) ~/ 7) * 7;

    return SkinCard(
      color: AppColors.paper,
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(
                  Icons.chevron_left,
                  color: AppColors.forest,
                ),
                onPressed: () => changeMonth(-1),
              ),

              Expanded(
                child: Text(
                  '${months[visibleMonth.month - 1]} '
                      '${visibleMonth.year}'.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.label(13),
                ),
              ),

              IconButton(
                tooltip: 'Next month',
                icon: const Icon(
                  Icons.chevron_right,
                  color: AppColors.forest,
                ),
                onPressed: () => changeMonth(1),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: weekdays.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: AppTextStyles.label(11),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cellCount,
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - offset + 1;

              if (dayNumber < 1 ||
                  dayNumber > daysInMonth) {
                return dayCell(null);
              }

              return dayCell(
                DateTime(
                  visibleMonth.year,
                  visibleMonth.month,
                  dayNumber,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget legendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: AppTextStyles.muted(11)),
      ],
    );
  }

  // Progress for the selected calendar date.
  Widget selectedDayCard() {
    final morningDone =
    completedFor(selectedDate, 'Morning');
    final eveningDone =
    completedFor(selectedDate, 'Evening');

    return SkinCard(
      color: AppColors.mist,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SELECTED DAY',
            style: AppTextStyles.label(10),
          ),

          const SizedBox(height: 10),

          Text(
            '${selectedDate.day} '
                '${months[selectedDate.month - 1]} '
                '${selectedDate.year}',
            style: AppTextStyles.display(24),
          ),

          const SizedBox(height: 18),

          progressRow(
            'Morning ritual',
            morningDone,
            totalFor('Morning'),
            Icons.wb_sunny_outlined,
          ),

          const SizedBox(height: 18),

          progressRow(
            'Evening ritual',
            eveningDone,
            totalFor('Evening'),
            Icons.nights_stay_outlined,
          ),
        ],
      ),
    );
  }

  Widget progressRow(
      String name,
      int done,
      int total,
      IconData icon,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 25,
          color: AppColors.forest,
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: AppTextStyles.body(13),
                    ),
                  ),
                  Text(
                    total == 0
                        ? 'Not set'
                        : '$done / $total',
                    style: AppTextStyles.label(11),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                backgroundColor: AppColors.sand,
                color: AppColors.forest,
              ),
            ],
          ),
        ),
      ],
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
      onTap: () => goTo(route, replace: true),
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
                Icons.center_focus_strong, 'Analyze', 16),
            navItem(Icons.spa_outlined, 'Routine', 26),
            navItem(
                Icons.local_mall_outlined, 'Products', 34),
            navItem(
                Icons.person_outline, 'Profile', 10),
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
        title: const Text('Routine Calendar'),
        actions: [
          IconButton(
            tooltip: 'Refresh calendar',
            onPressed: loadCalendar,
            icon: const Icon(
              Icons.refresh,
              color: AppColors.forest,
            ),
          ),
        ],
      ),

      bottomNavigationBar: buildBottomNav(),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
            const BoxConstraints(maxWidth: 520),
            child: RefreshIndicator(
              color: AppColors.forest,
              onRefresh: loadCalendar,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  24, 22, 24, 38,
                ),
                children: [
                  featureHeader(),

                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.all(45),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.forest,
                        ),
                      ),
                    )
                  else if (errorMessage != null) ...[
                    SkinNotice(errorMessage!),

                    const SizedBox(height: 16),

                    SkinButton(
                      'Try again',
                      onTap: loadCalendar,
                    ),
                  ] else ...[
                    calendarCard(),

                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 18,
                      runSpacing: 10,
                      children: [
                        legendItem(
                          AppColors.mist,
                          'Completed',
                        ),
                        legendItem(
                          AppColors.sand,
                          'In progress',
                        ),
                        legendItem(
                          AppColors.paper,
                          'No activity',
                        ),
                      ],
                    ),

                    const SizedBox(height: 21),

                    selectedDayCard(),

                    const SizedBox(height: 16),

                    const SkinNotice(
                      'History is compared with your '
                          'currently enabled routine steps. '
                          'Changing your routine may change '
                          'how earlier dates appear.',
                    ),

                    const SizedBox(height: 23),

                    SkinButton(
                      'Your routine',
                      onTap: () => goTo(26),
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
