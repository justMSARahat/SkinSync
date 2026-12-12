
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class RoutineCustomizationScreen extends StatefulWidget {
  const RoutineCustomizationScreen({super.key});

  @override
  State<RoutineCustomizationScreen> createState() =>
      _RoutineCustomizationScreenState();
}

class _RoutineCustomizationScreenState
    extends State<RoutineCustomizationScreen> {
  final supabase = Supabase.instance.client;

  String period = 'Morning';
  List<Map<String, dynamic>> steps = [];

  bool loading = true;
  bool busy = false;
  String? errorMessage;
  int requestId = 0;

  @override
  void initState() {
    super.initState();
    loadSteps();
  }

  String? get userId => supabase.auth.currentUser?.id;

  int get enabledCount =>
      steps.where((s) => s['is_enabled'] == true).length;

  void goTo(int id, {bool replace = false}) {
    AppRouter.go(context, id, replace: replace);
  }

  void message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // Read the selected user's routine.
  Future<void> loadSteps() async {
    final uid = userId;

    if (uid == null) {
      setState(() {
        loading = false;
        errorMessage = 'Please log in first.';
      });
      return;
    }

    final currentRequest = ++requestId;
    final currentPeriod = period;

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('user_routine_steps')
          .select(
        'id, step_name, step_order, is_enabled, period',
      )
          .eq('user_id', uid)
          .eq('period', currentPeriod)
          .order('step_order');

      if (!mounted ||
          currentRequest != requestId ||
          period != currentPeriod) {
        return;
      }

      setState(() {
        steps = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (error) {
      debugPrint('Load routine customization: $error');

      if (!mounted || currentRequest != requestId) return;

      setState(() {
        loading = false;
        errorMessage = 'Could not load your routine.';
      });
    }
  }

  void changePeriod(String newPeriod) {
    if (busy || loading || period == newPeriod) return;

    setState(() {
      period = newPeriod;
      steps = [];
    });

    loadSteps();
  }

  // A simple dialog for adding or renaming a step.

  Future<String?> askStepName({
    String? existingName,
  }) async {
    String enteredName = existingName ?? '';

    return await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.paper,
          title: Text(
            existingName == null
                ? 'Add skincare step'
                : 'Rename skincare step',
            style: AppTextStyles.title(23),
          ),
          content: TextFormField(
            initialValue: existingName ?? '',
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Step name',
              hintText: 'e.g. Cleanser',
            ),
            onChanged: (value) {
              enteredName = value;
            },
            onFieldSubmitted: (value) {
              Navigator.pop(dialogContext, value.trim());
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  enteredName.trim(),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }


  bool nameExists(String name, {String? exceptId}) {
    return steps.any((step) {
      return step['id'] != exceptId &&
          (step['step_name'] as String).toLowerCase() ==
              name.toLowerCase();
    });
  }

  // Add a new routine step.
  Future<void> addStep() async {
    if (busy || loading) return;

    final name = await askStepName();

    if (!mounted || name == null) return;

    if (name.isEmpty) {
      message('Enter a step name.');
      return;
    }

    if (nameExists(name)) {
      message('This step already exists.');
      return;
    }

    final uid = userId;
    if (uid == null) return;

    setState(() => busy = true);

    try {
      int nextOrder = 1;

      for (final step in steps) {
        final order = step['step_order'] as int;
        if (order >= nextOrder) nextOrder = order + 1;
      }

      await supabase.from('user_routine_steps').insert({
        'user_id': uid,
        'period': period,
        'step_name': name,
        'step_order': nextOrder,
        'is_enabled': true,
      });

      message('Step added successfully.');
    } on PostgrestException catch (error) {
      message(error.message);
    } catch (error) {
      debugPrint('Add step: $error');
      message('Could not add this step.');
    } finally {
      if (mounted) setState(() => busy = false);
    }

    if (mounted) await loadSteps();
  }

  // Rename a saved step.
  Future<void> renameStep(Map<String, dynamic> step) async {
    if (busy) return;

    final id = step['id'] as String;
    final oldName = step['step_name'] as String;

    final name = await askStepName(
      existingName: oldName,
    );

    if (!mounted || name == null) return;

    if (name.isEmpty) {
      message('Step name cannot be empty.');
      return;
    }

    if (name == oldName) return;

    if (nameExists(name, exceptId: id)) {
      message('This step already exists.');
      return;
    }

    final uid = userId;
    if (uid == null) return;

    setState(() => busy = true);

    try {
      await supabase
          .from('user_routine_steps')
          .update({'step_name': name})
          .eq('id', id)
          .eq('user_id', uid);

      message('Step renamed.');
    } on PostgrestException catch (error) {
      message(error.message);
    } catch (error) {
      debugPrint('Rename step: $error');
      message('Could not rename this step.');
    } finally {
      if (mounted) setState(() => busy = false);
    }

    if (mounted) await loadSteps();
  }

  // Turn an individual step on or off.
  Future<void> setEnabled(
      Map<String, dynamic> step,
      bool enabled,
      ) async {
    if (busy) return;

    final uid = userId;
    if (uid == null) return;

    setState(() => busy = true);

    try {
      await supabase
          .from('user_routine_steps')
          .update({'is_enabled': enabled})
          .eq('id', step['id'] as String)
          .eq('user_id', uid);

      message(enabled ? 'Step enabled.' : 'Step disabled.');
    } on PostgrestException catch (error) {
      message(error.message);
    } catch (error) {
      debugPrint('Toggle step: $error');
      message('Could not update the step.');
    } finally {
      if (mounted) setState(() => busy = false);
    }

    if (mounted) await loadSteps();
  }

  // Move a step up or down using the database function.
  Future<void> moveStep(int index, int direction) async {
    if (busy) return;

    final target = index + direction;

    if (target < 0 || target >= steps.length) return;

    setState(() => busy = true);

    try {
      await supabase.rpc(
        'skinsync_swap_routine_steps',
        params: {
          'p_first': steps[index]['id'],
          'p_second': steps[target]['id'],
        },
      );
    } on PostgrestException catch (error) {
      message(error.message);
    } catch (error) {
      debugPrint('Reorder step: $error');
      message('Could not change the step order.');
    } finally {
      if (mounted) setState(() => busy = false);
    }

    if (mounted) await loadSteps();
  }

  // Delete a step after user confirmation.
  Future<void> deleteStep(Map<String, dynamic> step) async {
    if (busy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.paper,
          title: Text(
            'Delete this step?',
            style: AppTextStyles.title(23),
          ),
          content: Text(
            'Remove "${step['step_name']}" from your '
                '$period routine?',
            style: AppTextStyles.body(13),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final uid = userId;
    if (uid == null) return;

    setState(() => busy = true);

    try {
      await supabase
          .from('user_routine_steps')
          .delete()
          .eq('id', step['id'] as String)
          .eq('user_id', uid);

      message('Step deleted.');
    } on PostgrestException catch (error) {
      message(error.message);
    } catch (error) {
      debugPrint('Delete step: $error');
      message('Could not delete this step.');
    } finally {
      if (mounted) setState(() => busy = false);
    }

    if (mounted) await loadSteps();
  }

  // Original styled step card with editing controls.
  Widget stepCard(int index) {
    final step = steps[index];
    final enabled = step['is_enabled'] == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkinCard(
        color: enabled
            ? AppColors.paper
            : AppColors.mist,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.sand,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${index + 1}'.padLeft(2, '0'),
                    style: AppTextStyles.label(12),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        step['step_name'] as String,
                        style: AppTextStyles.body(15).copyWith(
                          fontWeight: FontWeight.w600,
                          color: enabled
                              ? AppColors.forest
                              : AppColors.plum,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        enabled ? 'Active step' : 'Disabled',
                        style: AppTextStyles.muted(11),
                      ),
                    ],
                  ),
                ),

                Switch(
                  value: enabled,
                  activeTrackColor: AppColors.forest,
                  onChanged: busy
                      ? null
                      : (value) => setEnabled(step, value),
                ),
              ],
            ),

            const SizedBox(height: 9),

            const Divider(color: AppColors.sand),

            Row(
              children: [
                IconButton(
                  tooltip: 'Move up',
                  onPressed: busy || index == 0
                      ? null
                      : () => moveStep(index, -1),
                  icon: const Icon(Icons.arrow_upward),
                  color: AppColors.forest,
                ),

                IconButton(
                  tooltip: 'Move down',
                  onPressed: busy || index == steps.length - 1
                      ? null
                      : () => moveStep(index, 1),
                  icon: const Icon(Icons.arrow_downward),
                  color: AppColors.forest,
                ),

                const Spacer(),

                IconButton(
                  tooltip: 'Rename',
                  onPressed: busy
                      ? null
                      : () => renameStep(step),
                  icon: const Icon(Icons.edit_outlined),
                  color: AppColors.forest,
                ),

                IconButton(
                  tooltip: 'Delete',
                  onPressed: busy
                      ? null
                      : () => deleteStep(step),
                  icon: const Icon(Icons.delete_outline),
                  color: AppColors.plum,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget navItem(
      IconData icon,
      String label,
      int route,
      ) {
    final selected = route == 26;

    return InkWell(
      onTap: () {
        if (!busy) goTo(route, replace: true);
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
        title: const Text('Customize Routine'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: busy ? null : loadSteps,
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
            constraints:
            const BoxConstraints(maxWidth: 520),
            child: RefreshIndicator(
              color: AppColors.forest,
              onRefresh: loadSteps,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  24, 22, 24, 38,
                ),
                children: [
                  Text(
                    'SKINSYNC / YOUR SKIN STUDIO',
                    style: AppTextStyles.label(10),
                  ),

                  const SizedBox(height: 14),

                  Text(
                    'Made for\nyour skin.',
                    style: AppTextStyles.display(35),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Shape a ritual that feels right for you.',
                    style: AppTextStyles.muted(13),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: SkinButton(
                          'Morning',
                          outlined: period != 'Morning',
                          onTap: () => changePeriod('Morning'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SkinButton(
                          'Evening',
                          outlined: period != 'Evening',
                          onTap: () => changePeriod('Evening'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  SkinCard(
                    color: AppColors.mist,
                    child: Row(
                      children: [
                        Icon(
                          period == 'Morning'
                              ? Icons.wb_sunny_outlined
                              : Icons.nights_stay_outlined,
                          color: AppColors.forest,
                          size: 37,
                        ),

                        const SizedBox(width: 15),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${period.toUpperCase()} ROUTINE',
                                style: AppTextStyles.label(10),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$enabledCount active steps',
                                style: AppTextStyles.display(23),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 23),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'YOUR ROUTINE STEPS',
                          style: AppTextStyles.label(12),
                        ),
                      ),

                      TextButton.icon(
                        onPressed:
                        loading || busy ? null : addStep,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add step'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 13),

                  if (loading)
                    const Padding(
                      padding: EdgeInsets.all(35),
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
                      onTap: loadSteps,
                    ),
                  ] else if (steps.isEmpty) ...[
                    SkinCard(
                      color: AppColors.paper,
                      child: Column(
                        children: [
                          const Icon(
                            Icons.spa_outlined,
                            size: 43,
                            color: AppColors.forest,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Your routine is empty',
                            style: AppTextStyles.display(23),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Add your first skincare step.',
                            style: AppTextStyles.muted(13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SkinButton(
                      'Add first step',
                      onTap: addStep,
                    ),
                  ] else ...[
                    ...List.generate(
                      steps.length,
                      stepCard,
                    ),

                    const SizedBox(height: 12),

                    SkinButton(
                      'Add another step',
                      outlined: true,
                      onTap: busy ? null : addStep,
                    ),
                  ],

                  if (busy) ...[
                    const SizedBox(height: 14),
                    const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.forest,
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  SkinButton(
                    'Back to routines',
                    onTap: () => goTo(26),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
