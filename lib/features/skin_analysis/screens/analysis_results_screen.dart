
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../services/assessment_photo_service.dart';

class AnalysisResultsScreen extends StatefulWidget {
  const AnalysisResultsScreen({super.key});

  @override
  State<AnalysisResultsScreen> createState() =>
      _AnalysisResultsScreenState();
}

class _AnalysisResultsScreenState
    extends State<AnalysisResultsScreen> {
  final SupabaseClient supabase =
      Supabase.instance.client;

  final AssessmentPhotoService photoService =
  AssessmentPhotoService();

  bool isLoading = true;
  bool isSaving = false;
  bool onboardingCompleted = false;
  bool applyRoutine = true;

  String? errorMessage;
  String? assessmentId;

  Map<String, dynamic>? assessment;
  Map<String, dynamic>? recommendations;

  List<AssessmentPhoto> photos = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final arguments =
        ModalRoute.of(context)?.settings.arguments;

    if (arguments is String) {
      assessmentId = arguments;
    } else if (arguments is Map) {
      assessmentId =
          arguments['assessmentId']?.toString();
    }

    loadResults();
  }

  bool _initialized = false;

  Future<void> loadResults() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final user = supabase.auth.currentUser;

    if (user == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Please log in first.';
      });
      return;
    }

    try {
      Map<String, dynamic>? result;

      if (assessmentId != null &&
          assessmentId!.isNotEmpty) {
        result = await supabase
            .from('ai_assessments')
            .select()
            .eq('id', assessmentId!)
            .eq('user_id', user.id)
            .maybeSingle();
      } else {
        result = await supabase
            .from('ai_assessments')
            .select()
            .eq('user_id', user.id)
            .eq('status', 'completed')
            .order(
          'created_at',
          ascending: false,
        )
            .limit(1)
            .maybeSingle();
      }

      if (result == null) {
        throw StateError(
          'No saved assessment was found.',
        );
      }

      if (result['status'] != 'completed') {
        throw StateError(
          'This assessment is not completed yet.',
        );
      }

      assessmentId = result['id'].toString();

      final plan = await supabase
          .from('assessment_plan_suggestions')
          .select()
          .eq('assessment_id', assessmentId!)
          .eq('user_id', user.id)
          .maybeSingle();

      final profile = await supabase
          .from('profiles')
          .select('onboarding_completed_at')
          .eq('id', user.id)
          .maybeSingle();

      final savedPhotos =
      await photoService.getPhotos(
        assessmentId!,
      );

      if (!mounted) return;

      setState(() {
        assessment = result;
        recommendations = plan;
        photos = savedPhotos;

        onboardingCompleted =
            profile?['onboarding_completed_at'] !=
                null;

        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = error.toString();
      });
    }
  }

  List<dynamic> asList(dynamic value) {
    if (value is List) return value;
    return [];
  }

  Map<String, dynamic> asMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  String readableKey(String key) {
    final words = key.replaceAll('_', ' ');

    if (words.isEmpty) return key;

    return words[0].toUpperCase() +
        words.substring(1);
  }

  String readableValue(dynamic value) {
    if (value == null) return 'Not available';

    if (value is Map) {
      return value.entries.map((entry) {
        return '${readableKey(entry.key.toString())}: '
            '${readableValue(entry.value)}';
      }).join('\n');
    }

    if (value is List) {
      return value.map((item) {
        return '• ${readableValue(item)}';
      }).join('\n');
    }

    return value.toString();
  }

  String formatDate(dynamic value) {
    final date = DateTime.tryParse(
      value?.toString() ?? '',
    )?.toLocal();

    if (date == null) return 'Unknown date';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> confirmSetup() async {
    if (isSaving ||
        assessmentId == null ||
        onboardingCompleted) {
      return;
    }

    if (applyRoutine &&
        recommendations == null) {
      showMessage(
        'Routine suggestions are not available. '
            'Please choose not to apply them or retry.',
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await supabase.rpc(
        'skinsync_confirm_initial_setup',
        params: {
          'p_assessment_id': assessmentId,
          'p_apply_routine': applyRoutine,
        },
      );

      if (!mounted) return;

      showMessage(
        'Your SkinSync setup is complete!',
      );

      // The router checks onboarding status.
      AppRouter.go(
        context,
        9,
        replace: true,
      );
    } on PostgrestException catch (error) {
      showMessage(
        'Unable to complete setup: '
            '${error.message}',
      );
    } catch (_) {
      showMessage(
        'Could not complete setup. '
            'Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Widget sectionTitle(
      String title, {
        IconData? icon,
      }) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 14,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              color: AppColors.forest,
              size: 23,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.display(23),
            ),
          ),
        ],
      ),
    );
  }

  Widget contentCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.sand,
        ),
      ),
      child: child,
    );
  }

  Widget buildPhotos() {
    if (photos.isEmpty) {
      return contentCard(
        child: Text(
          'No photos are linked to this assessment.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) =>
        const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final photo = photos[index];

          return ClipRRect(
            borderRadius:
            BorderRadius.circular(16),
            child: Image.network(
              photo.signedUrl,
              width: 135,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) {
                return Container(
                  width: 135,
                  color: AppColors.mist,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.forest,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget buildObservations() {
    final observations = asList(
      assessment?['observations'],
    );

    if (observations.isEmpty) {
      return contentCard(
        child: Text(
          'No preliminary observations saved.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    return contentCard(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            'Visible skin observations',
            style: AppTextStyles.label(13),
          ),
          const SizedBox(height: 12),
          for (final observation in observations) ...[
            Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.circle,
                  size: 7,
                  color: AppColors.forest,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    readableValue(observation),
                    style: AppTextStyles.body(13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget buildReport() {
    final report = asMap(
      assessment?['report'],
    );

    if (report.isEmpty) {
      return contentCard(
        child: Text(
          'No final report is available.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    return Column(
      children: report.entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(
            bottom: 12,
          ),
          child: contentCard(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  readableKey(entry.key),
                  style: AppTextStyles.label(14),
                ),
                const SizedBox(height: 10),
                Text(
                  readableValue(entry.value),
                  style: AppTextStyles.body(13),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget buildRoutineSteps(
      String title,
      dynamic rawSteps,
      ) {
    final steps = asList(rawSteps);

    return contentCard(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.label(14),
          ),
          const SizedBox(height: 14),
          if (steps.isEmpty)
            Text(
              'No steps suggested.',
              style: AppTextStyles.muted(13),
            )
          else
            ...steps.asMap().entries.map((entry) {
              final item = entry.value;
              final map = asMap(item);

              final name = map.isNotEmpty
                  ? (map['name']?.toString() ??
                  'Step ${entry.key + 1}')
                  : item.toString();

              return Padding(
                padding: const EdgeInsets.only(
                  bottom: 13,
                ),
                child: Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.mist,
                      child: Text(
                        '${entry.key + 1}',
                        style: AppTextStyles.label(11),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: AppTextStyles.body(13),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget buildRecommendations() {
    if (recommendations == null) {
      return contentCard(
        child: Text(
          'No personalized routine suggestions '
              'are available for this assessment.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    final morningSteps =
    recommendations!['morning_steps'];

    final eveningSteps =
    recommendations!['evening_steps'];

    final productIds = asList(
      recommendations!['suggested_product_ids'],
    );

    final doctorGuidance =
    recommendations!['doctor_guidance']
        ?.toString()
        .trim();

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        buildRoutineSteps(
          'Morning routine',
          morningSteps,
        ),

        const SizedBox(height: 12),

        buildRoutineSteps(
          'Evening routine',
          eveningSteps,
        ),

        const SizedBox(height: 12),

        contentCard(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Text(
                'Suggested products',
                style: AppTextStyles.label(14),
              ),

              const SizedBox(height: 10),

              Text(
                productIds.isEmpty
                    ? 'No products suggested.'
                    : '${productIds.length} '
                    'product recommendations saved.',
                style: AppTextStyles.body(13),
              ),

              if (productIds.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Product details will be shown '
                      'when connected to the catalog.',
                  style: AppTextStyles.muted(12),
                ),
              ],
            ],
          ),
        ),

        if (doctorGuidance != null &&
            doctorGuidance.isNotEmpty) ...[
          const SizedBox(height: 12),
          contentCard(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'Professional care guidance',
                  style: AppTextStyles.label(14),
                ),
                const SizedBox(height: 10),
                Text(
                  doctorGuidance,
                  style: AppTextStyles.body(13),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget buildQuestionnaire() {
    final questions = asList(
      assessment?['questions'],
    );

    final answers =
    assessment?['answers'];

    if (questions.isEmpty) {
      return contentCard(
        child: Text(
          'No questionnaire was saved.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    return contentCard(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            '${questions.length} questions answered',
            style: AppTextStyles.label(14),
          ),

          const SizedBox(height: 12),

          for (int i = 0; i < questions.length; i++) ...[
            Text(
              '${i + 1}. '
                  '${asMap(questions[i])['question'] ?? readableValue(questions[i])}',
              style: AppTextStyles.body(13)
                  .copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Saved response: '
                  '${answerForQuestion(questions[i], answers, i)}',
              style: AppTextStyles.muted(12),
            ),

            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  String answerForQuestion(
      dynamic question,
      dynamic answers,
      int index,
      ) {
    final questionMap = asMap(question);

    final id = questionMap['id']?.toString();

    if (answers is Map) {
      if (id != null && answers.containsKey(id)) {
        return readableValue(answers[id]);
      }

      if (answers.containsKey(index.toString())) {
        return readableValue(
          answers[index.toString()],
        );
      }
    }

    if (answers is List &&
        index < answers.length) {
      return readableValue(answers[index]);
    }

    return 'Not recorded';
  }

  Widget buildConfirmation() {
    if (onboardingCompleted) {
      return contentCard(
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: AppColors.forest,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Your initial SkinSync setup '
                    'is already complete.',
                style: AppTextStyles.body(13),
              ),
            ),
          ],
        ),
      );
    }

    return contentCard(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            'Complete your skin profile',
            style: AppTextStyles.display(22),
          ),

          const SizedBox(height: 10),

          Text(
            'Review the suggestions before '
                'saving them to your routine.',
            style: AppTextStyles.muted(13),
          ),

          const SizedBox(height: 16),

          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Apply suggested skincare routine',
              style: AppTextStyles.body(13),
            ),
            subtitle: Text(
              'You can also complete setup '
                  'without applying the routine.',
              style: AppTextStyles.muted(11),
            ),
            activeColor: AppColors.forest,
            value: applyRoutine,
            onChanged: recommendations == null
                ? null
                : (value) {
              setState(() {
                applyRoutine = value;
              });
            },
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
              isSaving ? null : confirmSetup,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: AppColors.paper,
                padding:
                const EdgeInsets.symmetric(
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(14),
                ),
              ),
              child: isSaving
                  ? const SizedBox(
                height: 20,
                width: 20,
                child:
                CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Confirm & complete setup',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.forest,
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppColors.forest,
              ),
              const SizedBox(height: 16),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: AppTextStyles.body(14),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: loadResults,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 600,
          ),
          child: RefreshIndicator(
            onRefresh: loadResults,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'SKINSYNC / SKIN STUDIO',
                  style: AppTextStyles.label(10),
                ),

                const SizedBox(height: 14),

                Text(
                  'Your skin insights',
                  style: AppTextStyles.display(34),
                ),

                const SizedBox(height: 10),

                Text(
                  formatDate(
                    assessment?['completed_at'] ??
                        assessment?['created_at'],
                  ),
                  style: AppTextStyles.muted(13),
                ),

                const SizedBox(height: 12),

                Text(
                  'These AI-assisted observations '
                      'are informational and not a '
                      'medical diagnosis.',
                  style: AppTextStyles.muted(12),
                ),

                const SizedBox(height: 32),

                sectionTitle(
                  'Your photos',
                  icon: Icons.photo_library_outlined,
                ),

                buildPhotos(),

                const SizedBox(height: 30),

                sectionTitle(
                  'Photo observations',
                  icon: Icons.visibility_outlined,
                ),

                buildObservations(),

                const SizedBox(height: 30),

                sectionTitle(
                  'Your assessment',
                  icon: Icons.auto_awesome_outlined,
                ),

                buildReport(),

                const SizedBox(height: 30),

                sectionTitle(
                  'Personalized care',
                  icon: Icons.spa_outlined,
                ),

                buildRecommendations(),

                const SizedBox(height: 30),

                sectionTitle(
                  'Your answers',
                  icon: Icons.quiz_outlined,
                ),

                buildQuestionnaire(),

                const SizedBox(height: 30),

                buildConfirmation(),

                if (onboardingCompleted) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      AppRouter.go(
                        context,
                        9,
                        replace: true,
                      );
                    },
                    child: const Text(
                      'Back to Home',
                    ),
                  ),
                ],

                const SizedBox(height: 35),
              ],
            ),
          ),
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
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Skin Analysis Results',
          style: AppTextStyles.body(14),
        ),
      ),

      // Bottom navigation is intentionally hidden.
      // After initial setup, navigation to Home
      // restores the original five-tab menu.
      bottomNavigationBar: null,

      body: buildBody(),
    );
  }
}
