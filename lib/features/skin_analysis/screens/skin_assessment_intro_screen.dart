
import 'package:flutter/material.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class SkinAssessmentIntroScreen extends StatelessWidget {
  const SkinAssessmentIntroScreen({super.key});

  Widget _stepCard({
    required int number,
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.sand),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 51,
            height: 51,
            decoration: BoxDecoration(
              color: AppColors.mist,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: AppColors.forest,
              size: 27,
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STEP $number',
                  style: AppTextStyles.label(10),
                ),

                const SizedBox(height: 5),

                Text(
                  title,
                  style: AppTextStyles.body(15).copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  description,
                  style: AppTextStyles.muted(12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _privacyNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppColors.forest,
              ),

              const SizedBox(width: 10),

              Text(
                'Your privacy matters',
                style: AppTextStyles.label(13),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Your submitted photo and assessment '
                'history will be stored privately in '
                'SkinSync under your account. Your photo '
                'will also be sent to the configured AI '
                'service if you consent on the preview page.',
            style: AppTextStyles.body(12),
          ),

          const SizedBox(height: 12),

          Text(
            'AI-generated skin observations are not '
                'a medical diagnosis. Consult a qualified '
                'professional for persistent or concerning '
                'skin symptoms.',
            style: AppTextStyles.muted(11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,

      bottomNavigationBar: null,

      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Skin assessment',
          style: AppTextStyles.body(14),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 550,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                24,
                20,
                24,
                34,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SKINSYNC / YOUR SKIN STUDIO',
                    style: AppTextStyles.label(10),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Get to know\nyour skin.',
                    style: AppTextStyles.display(37),
                  ),

                  const SizedBox(height: 14),

                  Text(
                    'Let\'s understand your skincare '
                        'needs with a photo, a few '
                        'personalized questions, and '
                        'AI-assisted recommendations.',
                    style: AppTextStyles.muted(14),
                  ),

                  const SizedBox(height: 30),

                  _stepCard(
                    number: 1,
                    icon: Icons.camera_alt_outlined,
                    title: 'Take or upload a photo',
                    description:
                    'Choose a clear facial image '
                        'with natural lighting.',
                  ),

                  _stepCard(
                    number: 2,
                    icon: Icons.auto_awesome_outlined,
                    title: 'AI-assisted observations',
                    description:
                    'The AI reviews visible image '
                        'characteristics and prepares '
                        'questions for you.',
                  ),

                  _stepCard(
                    number: 3,
                    icon: Icons.quiz_outlined,
                    title: 'Answer personalized questions',
                    description:
                    'Tell us about your skin type, '
                        'routine, sensitivities, and '
                        'skincare preferences.',
                  ),

                  _stepCard(
                    number: 4,
                    icon: Icons.spa_outlined,
                    title: 'Review your skincare plan',
                    description:
                    'Read the final report, review '
                        'suggested products and routines, '
                        'and choose whether to apply them.',
                  ),

                  const SizedBox(height: 17),

                  _privacyNotice(),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        AppRouter.go(context, 19);
                      },
                      icon: const Icon(
                        Icons.photo_library_outlined,
                      ),
                      label: const Text(
                        'Get started',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: AppColors.paper,
                        padding: const EdgeInsets.symmetric(
                          vertical: 17,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        AppRouter.go(context, 18);
                      },
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                      ),
                      label: const Text(
                        'Open camera instead',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.forest,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Center(
                    child: Text(
                      'You will be asked for consent '
                          'before photo processing.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.muted(11),
                    ),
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
