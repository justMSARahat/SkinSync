
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class SkinAssessmentQuestionnaireScreen
    extends StatefulWidget {
  const SkinAssessmentQuestionnaireScreen({
    super.key,
  });

  @override
  State<SkinAssessmentQuestionnaireScreen>
  createState() =>
      _SkinAssessmentQuestionnaireScreenState();
}

class _SkinAssessmentQuestionnaireScreenState
    extends State<SkinAssessmentQuestionnaireScreen> {
  final SupabaseClient supabase =
      Supabase.instance.client;

  bool isLoading = true;
  bool isSubmitting = false;
  bool _initialized = false;

  String? errorMessage;
  String? assessmentId;

  List<Map<String, dynamic>> questions = [];

  final Map<String, List<String>> answers = {};

  int currentIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is String && args.isNotEmpty) {
      assessmentId = args;
    } else if (args is Map) {
      final id = args['assessmentId']?.toString();
      if (id != null && id.isNotEmpty) {
        assessmentId = id;
      }
    }

    loadQuestions();
  }

  String _questionId(
      Map<String, dynamic> question,
      int index,
      ) {
    return question['id']?.toString() ??
        'question_$index';
  }

  String _questionTitle(
      Map<String, dynamic> question,
      ) {
    return (question['question'] ??
        question['text'] ??
        question['title'] ??
        'Question')
        .toString();
  }

  bool _allowsMultiple(
      Map<String, dynamic> question,
      ) {
    final type = (question['type'] ??
        question['question_type'] ??
        'single_choice')
        .toString()
        .toLowerCase();

    return question['multiple'] == true ||
        type == 'multiple_choice' ||
        type == 'multi_select' ||
        type == 'multiple';
  }

  List<Map<String, String>> _options(
      Map<String, dynamic> question,
      ) {
    final raw = question['options'] ??
        question['choices'] ??
        question['answers'];

    if (raw is! List) return [];

    return raw.map<Map<String, String>>((item) {
      if (item is Map) {
        final value = (item['value'] ??
            item['id'] ??
            item['label'] ??
            item['text'] ??
            '')
            .toString();

        final label = (item['label'] ??
            item['text'] ??
            item['title'] ??
            value)
            .toString();

        return {
          'value': value,
          'label': label,
        };
      }

      return {
        'value': item.toString(),
        'label': item.toString(),
      };
    }).where((item) {
      return item['value']!.isNotEmpty &&
          item['label']!.isNotEmpty;
    }).toList();
  }

  Future<void> loadQuestions() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Please log in first.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      Map<String, dynamic>? assessment;

      if (assessmentId != null) {
        assessment = await supabase
            .from('ai_assessments')
            .select('id, status, questions, answers')
            .eq('id', assessmentId!)
            .eq('user_id', user.id)
            .maybeSingle();
      } else {
        assessment = await supabase
            .from('ai_assessments')
            .select('id, status, questions, answers')
            .eq('user_id', user.id)
            .eq('status', 'questions_ready')
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
      }

      if (assessment == null) {
        throw StateError(
          'No pending AI questionnaire was found.',
        );
      }

      if (assessment['status'] == 'completed') {
        if (!mounted) return;
        _openResults(assessment['id'].toString());
        return;
      }

      if (assessment['status'] != 'questions_ready') {
        throw StateError(
          'Questions are not ready yet.',
        );
      }

      final rawQuestions = assessment['questions'];

      if (rawQuestions is! List ||
          rawQuestions.isEmpty) {
        throw StateError(
          'The AI has not generated questions yet.',
        );
      }

      final parsed = rawQuestions.map((item) {
        if (item is! Map) {
          throw const FormatException(
            'Invalid questionnaire data.',
          );
        }

        return Map<String, dynamic>.from(item);
      }).toList();

      for (final question in parsed) {
        if (_options(question).isEmpty) {
          throw const FormatException(
            'A questionnaire item has no options.',
          );
        }
      }

      final uniqueIds = <String>{};
      for (int i = 0; i < parsed.length; i++) {
        if (!uniqueIds.add(_questionId(parsed[i], i))) {
          throw const FormatException(
            'Duplicate question IDs received.',
          );
        }
      }

      assessmentId = assessment['id'].toString();

      // Restore previously stored answers, if present.
      final saved = assessment['answers'];

      answers.clear();

      if (saved is Map) {
        for (int i = 0; i < parsed.length; i++) {
          final id = _questionId(parsed[i], i);
          final existing = saved[id];

          if (existing is List) {
            answers[id] = existing
                .map((value) => value.toString())
                .toList();
          } else if (existing != null) {
            answers[id] = [existing.toString()];
          }
        }
      }

      if (!mounted) return;

      setState(() {
        questions = parsed;
        currentIndex = 0;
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

  void _selectAnswer(
      String questionId,
      String value,
      bool multiple,
      ) {
    if (isSubmitting) return;

    setState(() {
      if (!multiple) {
        answers[questionId] = [value];
      } else {
        final selected =
        List<String>.from(answers[questionId] ?? []);

        if (selected.contains(value)) {
          selected.remove(value);
        } else {
          selected.add(value);
        }

        answers[questionId] = selected;
      }
    });
  }

  bool _currentAnswered() {
    if (questions.isEmpty) return false;

    final id = _questionId(
      questions[currentIndex],
      currentIndex,
    );

    return answers[id]?.isNotEmpty == true;
  }

  bool _allAnswered() {
    for (int i = 0; i < questions.length; i++) {
      final id = _questionId(questions[i], i);

      if (answers[id]?.isNotEmpty != true) {
        return false;
      }
    }

    return true;
  }

  void _next() {
    if (!_currentAnswered()) {
      _showMessage(
        'Please select an answer to continue.',
      );
      return;
    }

    if (currentIndex < questions.length - 1) {
      setState(() {
        currentIndex++;
      });
    } else {
      submitAnswers();
    }
  }

  void _previous() {
    if (currentIndex > 0) {
      setState(() {
        currentIndex--;
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openResults(String id) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/screen/22',
          (route) => false,
      arguments: {
        'assessmentId': id,
      },
    );
  }

  Future<void> submitAnswers() async {
    if (isSubmitting || assessmentId == null) return;

    if (!_allAnswered()) {
      _showMessage(
        'Please answer all questions first.',
      );
      return;
    }

    setState(() {
      isSubmitting = true;
      errorMessage = null;
    });

    try {
      final normalizedAnswers = <String, dynamic>{};

      for (int i = 0; i < questions.length; i++) {
        final id = _questionId(questions[i], i);
        final selected = answers[id] ?? [];

        normalizedAnswers[id] =
        _allowsMultiple(questions[i])
            ? selected
            : selected.first;
      }

      // The backend validates ownership, questions,
      // answers and produces the final AI report.
      //
      // The service-role backend is responsible
      // for persisting answers, report, suggestions,
      // and changing the status to "completed".
      await supabase.functions.invoke(
        'skin-assessment',
        body: {
          'action': 'finalize',
          'assessmentId': assessmentId,
          'answers': normalizedAnswers,
        },
      );

      // Verify that the final report was saved.
      final saved = await supabase
          .from('ai_assessments')
          .select('status, report')
          .eq('id', assessmentId!)
          .eq(
        'user_id',
        supabase.auth.currentUser!.id,
      )
          .maybeSingle();

      if (saved == null ||
          saved['status'] != 'completed' ||
          saved['report'] == null) {
        throw StateError(
          'The final report is not saved yet. '
              'Please retry after checking the backend.',
        );
      }

      if (!mounted) return;

      _openResults(assessmentId!);
    } on FunctionException catch (error) {
      _showMessage(
        'AI service error: $error',
      );
    } on PostgrestException catch (error) {
      _showMessage(
        'Database error: ${error.message}',
      );
    } catch (error) {
      _showMessage(error.toString());
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  Widget _buildQuestion() {
    final question = questions[currentIndex];

    final questionId =
    _questionId(question, currentIndex);

    final multiple = _allowsMultiple(question);

    final options = _options(question);

    final selected = answers[questionId] ?? [];

    final progress =
        (currentIndex + 1) / questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SKINSYNC / PERSONALIZED QUESTIONS',
          style: AppTextStyles.label(10),
        ),

        const SizedBox(height: 18),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Question ${currentIndex + 1}',
              style: AppTextStyles.label(13),
            ),
            Text(
              '${currentIndex + 1} of ${questions.length}',
              style: AppTextStyles.muted(12),
            ),
          ],
        ),

        const SizedBox(height: 12),

        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            color: AppColors.forest,
            backgroundColor: AppColors.sand,
          ),
        ),

        const SizedBox(height: 30),

        Text(
          _questionTitle(question),
          style: AppTextStyles.display(29),
        ),

        const SizedBox(height: 12),

        Text(
          multiple
              ? 'Select all options that apply.'
              : 'Select one answer.',
          style: AppTextStyles.muted(13),
        ),

        const SizedBox(height: 28),

        ...options.map((option) {
          final value = option['value']!;
          final label = option['label']!;

          final isSelected = selected.contains(value);

          return Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: InkWell(
              onTap: isSubmitting
                  ? null
                  : () => _selectAnswer(
                questionId,
                value,
                multiple,
              ),
              borderRadius: BorderRadius.circular(17),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 17,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.mist
                      : AppColors.paper,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.forest
                        : AppColors.sand,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      multiple
                          ? (isSelected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank)
                          : (isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked),
                      color: AppColors.forest,
                      size: 24,
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Text(
                        label,
                        style: AppTextStyles.body(14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 27),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed:
            isSubmitting || !_currentAnswered()
                ? null
                : _next,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.paper,
              padding: const EdgeInsets.symmetric(
                vertical: 17,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: isSubmitting
                ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : Text(
              currentIndex == questions.length - 1
                  ? 'Generate my skin report'
                  : 'Continue',
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (currentIndex > 0)
          Center(
            child: TextButton(
              onPressed: isSubmitting ? null : _previous,
              child: const Text('Previous question'),
            ),
          ),

        const SizedBox(height: 25),

        Text(
          'Your responses will be saved with this '
              'assessment when you submit the questionnaire.',
          style: AppTextStyles.muted(11),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.info_outline,
            color: AppColors.forest,
            size: 55,
          ),

          const SizedBox(height: 20),

          Text(
            'Questionnaire unavailable',
            style: AppTextStyles.display(25),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          Text(
            errorMessage ?? 'Something went wrong.',
            style: AppTextStyles.body(13),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: loadQuestions,
            child: const Text('Try again'),
          ),

          TextButton(
            onPressed: () {
              AppRouter.go(context, 9, replace: true);
            },
            child: const Text(
              'Return to assessment',
            ),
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
        leading: IconButton(
          onPressed: isSubmitting ? null : _previous,
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          'Skin questionnaire',
          style: AppTextStyles.body(14),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 550,
            ),
            child: isLoading
                ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.forest,
              ),
            )
                : errorMessage != null
                ? Padding(
              padding: const EdgeInsets.all(24),
              child: _buildError(),
            )
                : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: _buildQuestion(),
            ),
          ),
        ),
      ),
    );
  }
}
