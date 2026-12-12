
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

class SkincareStepDetailsScreen extends StatefulWidget {
  const SkincareStepDetailsScreen({
    super.key,
    this.stepId,
  });

  // ID of the routine step selected on ID 29.
  final String? stepId;

  @override
  State<SkincareStepDetailsScreen> createState() =>
      _SkincareStepDetailsScreenState();
}

class _SkincareStepDetailsScreenState
    extends State<SkincareStepDetailsScreen> {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;

  String? selectedStepId;
  String stepName = '';
  String period = '';

  @override
  void initState() {
    super.initState();
    loadStep();
  }

  // Load the selected step from the user's database.
  Future<void> loadStep() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Please log in to view this step.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      Map<String, dynamic>? step;

      if (widget.stepId != null) {
        // A specific step was selected on ID 29.
        step = await supabase
            .from('user_routine_steps')
            .select('id, step_name, period')
            .eq('id', widget.stepId!)
            .eq('user_id', user.id)
            .maybeSingle();
      } else {
        // When opened directly from the screen browser,
        // use the first enabled morning step.
        final results = await supabase
            .from('user_routine_steps')
            .select('id, step_name, period')
            .eq('user_id', user.id)
            .eq('period', 'Morning')
            .eq('is_enabled', true)
            .order('step_order')
            .limit(1);

        if (results.isNotEmpty) {
          step = results.first;
        }
      }

      if (!mounted) return;

      if (step == null) {
        setState(() {
          isLoading = false;
          errorMessage = 'No skincare step found.';
        });
        return;
      }

      setState(() {
        selectedStepId = step!['id'] as String;
        stepName = step['step_name'] as String;
        period = step['period'] as String;
        isLoading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = error.message;
      });
    } catch (error) {
      debugPrint('Step details error: $error');

      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load step details.';
      });
    }
  }

  // Educational description based on the saved step name.
  // These are guidance texts, not AI-generated assessments.
  String get stepDescription {
    switch (stepName.toLowerCase()) {
      case 'cleanser':
      case 'double cleansing':
        return 'Cleanse gently to remove dirt, oil, and '
            'daily buildup. Avoid harsh rubbing or '
            'cleansing that leaves your skin irritated.';

      case 'toner':
      case 'hydrating toner':
        return 'If you use a toner, choose a gentle '
            'formula that suits your skin. '
            'Toner is an optional skincare step.';

      case 'serum':
      case 'treatment':
      case 'treatment serum':
        return 'Use treatments according to their '
            'instructions. Introduce active '
            'ingredients gradually and monitor '
            'your skin for irritation.';

      case 'moisturizer':
        return 'After cleansing, apply a gentle '
            'moisturizer appropriate for your skin. '
            'Introduce new products gradually.';

      case 'sunscreen':
        return 'Apply broad-spectrum sunscreen '
            'with SPF 30 or higher when appropriate. '
            'Reapply according to the product '
            'instructions, especially outdoors.';

      case 'lip balm':
        return 'Use a gentle lip balm to help '
            'maintain moisture and reduce dryness.';

      default:
        return 'Follow the instructions for this '
            'skincare step and choose products '
            'appropriate for your skin. '
            'Stop using a product if it causes '
            'significant irritation.';
    }
  }

  void goTo(int screenId) {
    AppRouter.go(context, screenId);
  }

  // Original text helpers.
  Widget spacer([double height = 16]) {
    return SizedBox(height: height);
  }

  Widget title(String value, [double size = 33]) {
    return Text(
      value,
      style: AppTextStyles.display(size),
    );
  }

  Widget copy(String value, {double size = 13}) {
    return Text(
      value,
      style: AppTextStyles.muted(size),
    );
  }

  // Original ID 30 heading.
  Widget featureHeader(String heading, String subtitle) {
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

  // Reuse your original image component.
  Widget picture() {
    return const BotanicalArt(
      height: 275,
      assetPath:
      'lib/assets/images/products/moisturizer.jpg',
      tint: AppColors.blush,
    );
  }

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
          AppRouter.go(
            context,
            screenId,
            replace: true,
          );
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
              color: selected
                  ? AppColors.forest
                  : AppColors.plum,
              size: 22,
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

  // Original SkinSync bottom navigation.
  Widget buildBottomNav() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 5, 4, 4),
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(
            top: BorderSide(
              color: AppColors.sand,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            navItem(Icons.home_outlined, 'Home', 9),
            navItem(Icons.center_focus_strong, 'Analyze', 16),
            navItem(Icons.spa_outlined, 'Routine', 26),
            navItem(Icons.local_mall_outlined, 'Products', 34),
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
        title: Text(
          'Skincare Step Details',
          style: AppTextStyles.body(14),
        ),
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
                : ListView(
              padding: const EdgeInsets.fromLTRB(
                24, 22, 24, 38,
              ),
              children: errorMessage != null
                  ? [
                SkinNotice(errorMessage!),
                spacer(20),
                SkinButton(
                  'Try again',
                  onTap: loadStep,
                ),
                spacer(12),
                SkinButton(
                  'My Routine',
                  outlined: true,
                  onTap: () => goTo(26),
                ),
              ]
                  : [
                // Original page heading.
                featureHeader(
                  'The art of care',
                  'A closer look at your next step.',
                ),

                // Original artwork placement.
                picture(),

                spacer(20),

                // Saved routine step name.
                title(stepName, 27),

                spacer(6),

                // Morning or evening label.
                Text(
                  '$period routine',
                  style: AppTextStyles.label(11),
                ),

                spacer(9),

                // Description for this step.
                copy(
                  stepDescription,
                  size: 14,
                ),

                spacer(19),

                // Original products button.
                SkinButton(
                  'See suggested products',
                  onTap: () => goTo(41),
                ),

                spacer(12),

                SkinButton(
                  'Back to routine',
                  outlined: true,
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
