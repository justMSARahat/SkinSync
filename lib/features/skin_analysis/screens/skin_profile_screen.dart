
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class SkinProfileScreen extends StatefulWidget {
  const SkinProfileScreen({super.key});

  @override
  State<SkinProfileScreen> createState() =>
      _SkinProfileScreenState();
}

class _SkinProfileScreenState
    extends State<SkinProfileScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  bool _initialized = false;
  bool _isLoading = true;
  bool _onboardingCompleted = false;

  String? _assessmentId;
  String? _errorMessage;

  String _name = '';
  String _skinType = 'Not selected';

  Map<String, dynamic>? _assessment;
  Map<String, dynamic> _report = {};

  List<Map<String, dynamic>> _questions = [];

  dynamic _answers;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final arguments =
        ModalRoute.of(context)?.settings.arguments;

    if (arguments is String &&
        arguments.isNotEmpty) {
      _assessmentId = arguments;
    } else if (arguments is Map) {
      final value =
      arguments['assessmentId']?.toString();

      if (value != null && value.isNotEmpty) {
        _assessmentId = value;
      }
    }

    _loadSkinProfile();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  List<Map<String, dynamic>> _asQuestionList(
      dynamic value,
      ) {
    if (value is! List) return [];

    return value.map((item) {
      if (item is Map) {
        return Map<String, dynamic>.from(item);
      }

      return <String, dynamic>{
        'question': item.toString(),
      };
    }).toList();
  }

  Future<void> _loadSkinProfile() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Please log in first.';
      });

      return;
    }

    try {
      final profile = await _supabase
          .from('profiles')
          .select(
        'full_name, skin_type, '
            'onboarding_completed_at',
      )
          .eq('id', user.id)
          .maybeSingle();

      Map<String, dynamic>? assessment;

      if (_assessmentId != null) {
        assessment = await _supabase
            .from('ai_assessments')
            .select(
          'id, status, created_at, completed_at, '
              'questions, answers, observations, report',
        )
            .eq('id', _assessmentId!)
            .eq('user_id', user.id)
            .maybeSingle();
      } else {
        assessment = await _supabase
            .from('ai_assessments')
            .select(
          'id, status, created_at, completed_at, '
              'questions, answers, observations, report',
        )
            .eq('user_id', user.id)
            .eq('status', 'completed')
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
      }

      if (!mounted) return;

      setState(() {
        _name =
            profile?['full_name']?.toString() ??
                user.userMetadata?['full_name']
                    ?.toString() ??
                '';

        final savedSkinType =
        profile?['skin_type']?.toString();

        _skinType = savedSkinType != null &&
            savedSkinType.trim().isNotEmpty
            ? savedSkinType
            : 'Not selected';

        _onboardingCompleted =
            profile?['onboarding_completed_at'] !=
                null;

        _assessment = assessment;

        if (assessment != null) {
          _assessmentId =
              assessment['id'].toString();

          _questions = _asQuestionList(
            assessment['questions'],
          );

          _answers = assessment['answers'];

          _report = _asMap(
            assessment['report'],
          );
        } else {
          _questions = [];
          _answers = null;
          _report = {};
        }

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  String _humanize(String value) {
    final text = value.replaceAll('_', ' ').trim();

    if (text.isEmpty) return 'Information';

    return text[0].toUpperCase() +
        text.substring(1);
  }

  String _formatValue(dynamic value) {
    if (value == null) return 'Not recorded';

    if (value is List) {
      if (value.isEmpty) return 'Not recorded';

      return value
          .map((item) => '• ${_formatValue(item)}')
          .join('\n');
    }

    if (value is Map) {
      if (value.isEmpty) return 'Not recorded';

      return value.entries
          .map(
            (entry) =>
        '${_humanize(entry.key.toString())}: '
            '${_formatValue(entry.value)}',
      )
          .join('\n');
    }

    return value.toString();
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(
      value?.toString() ?? '',
    )?.toLocal();

    if (date == null) return 'Not available';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _questionText(
      Map<String, dynamic> question,
      ) {
    return (question['question'] ??
        question['text'] ??
        question['title'] ??
        'Question')
        .toString();
  }

  String _answerFor(
      Map<String, dynamic> question,
      int index,
      ) {
    final id = question['id']?.toString() ??
        'question_$index';

    dynamic value;

    if (_answers is Map) {
      final map = _asMap(_answers);

      value = map[id] ?? map[index.toString()];
    } else if (_answers is List) {
      final list = _answers as List;

      if (index < list.length) {
        value = list[index];
      }
    }

    if (value == null) return 'Not recorded';

    final options = question['options'];

    String resolveOption(dynamic selected) {
      if (options is List) {
        for (final option in options) {
          if (option is Map) {
            final map = _asMap(option);

            final optionValue = (
                map['value'] ??
                    map['id'] ??
                    map['label'] ??
                    map['text']
            )?.toString();

            if (optionValue ==
                selected.toString()) {
              return (map['label'] ??
                  map['text'] ??
                  selected)
                  .toString();
            }
          }
        }
      }

      return selected.toString();
    }

    if (value is List) {
      return value.map(resolveOption).join(', ');
    }

    return resolveOption(value);
  }

  Widget _card({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.sand,
        ),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 29,
        bottom: 14,
      ),
      child: Text(
        text,
        style: AppTextStyles.display(24),
      ),
    );
  }

  Widget _profileHeader() {
    return _card(
      child: Column(
        children: [
          const CircleAvatar(
            radius: 46,
            backgroundColor: AppColors.mist,
            child: Icon(
              Icons.face_outlined,
              size: 48,
              color: AppColors.forest,
            ),
          ),

          const SizedBox(height: 16),

          Text(
            _name.trim().isEmpty
                ? 'My skin profile'
                : _name,
            textAlign: TextAlign.center,
            style: AppTextStyles.display(25),
          ),

          const SizedBox(height: 9),

          Text(
            'Your personal skincare information',
            textAlign: TextAlign.center,
            style: AppTextStyles.muted(12),
          ),

          const SizedBox(height: 22),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.mist,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                Text(
                  'Recorded skin type',
                  style: AppTextStyles.label(11),
                ),

                const SizedBox(height: 8),

                Text(
                  _skinType,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display(24),
                ),

                const SizedBox(height: 7),

                Text(
                  'Based on your saved profile selection',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.muted(11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _assessmentSummary() {
    final assessment = _assessment;

    if (assessment == null) {
      return _card(
        child: Column(
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 43,
              color: AppColors.forest,
            ),

            const SizedBox(height: 12),

            Text(
              'No completed assessment yet',
              style: AppTextStyles.body(14),
            ),

            const SizedBox(height: 9),

            Text(
              'Complete your first AI skin '
                  'assessment to see your results here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.muted(12),
            ),

            const SizedBox(height: 18),

            OutlinedButton(
              onPressed: () {
                AppRouter.go(
                  context,
                  9,
                  replace: true,
                );
              },
              child: const Text(
                'Continue assessment',
              ),
            ),
          ],
        ),
      );
    }

    final status =
        assessment['status']?.toString() ??
            'unknown';

    final date = assessment['completed_at'] ??
        assessment['created_at'];

    return _card(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                color: AppColors.forest,
                size: 27,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  'Saved AI assessment',
                  style: AppTextStyles.label(15),
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          Text(
            'Assessment date',
            style: AppTextStyles.label(12),
          ),

          const SizedBox(height: 6),

          Text(
            _formatDate(date),
            style: AppTextStyles.body(13),
          ),

          const SizedBox(height: 15),

          Text(
            'Status',
            style: AppTextStyles.label(12),
          ),

          const SizedBox(height: 6),

          Text(
            _humanize(status),
            style: AppTextStyles.body(13),
          ),

          const SizedBox(height: 15),

          Text(
            'Questionnaire',
            style: AppTextStyles.label(12),
          ),

          const SizedBox(height: 6),

          Text(
            '${_questions.length} saved questions',
            style: AppTextStyles.body(13),
          ),

          if (status == 'completed') ...[
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed(
                    '/screen/22',
                    arguments: {
                      'assessmentId': _assessmentId,
                    },
                  );
                },
                child: const Text(
                  'View full assessment report',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reportSummary() {
    if (_report.isEmpty) {
      return _card(
        child: Text(
          'No final AI report is saved '
              'for this assessment.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    return Column(
      children: _report.entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(
            bottom: 12,
          ),
          child: _card(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  _humanize(entry.key),
                  style: AppTextStyles.label(14),
                ),

                const SizedBox(height: 10),

                Text(
                  _formatValue(entry.value),
                  style: AppTextStyles.body(13),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _questionnaireSection() {
    if (_questions.isEmpty) {
      return _card(
        child: Text(
          'No saved questionnaire is available.',
          style: AppTextStyles.muted(13),
        ),
      );
    }

    return Column(
      children: _questions.asMap().entries.map((entry) {
        final index = entry.key;
        final question = entry.value;

        return Padding(
          padding: const EdgeInsets.only(
            bottom: 12,
          ),
          child: _card(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'QUESTION ${index + 1}',
                  style: AppTextStyles.label(10),
                ),

                const SizedBox(height: 10),

                Text(
                  _questionText(question),
                  style: AppTextStyles.body(14)
                      .copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Your answer',
                  style: AppTextStyles.label(11),
                ),

                const SizedBox(height: 6),

                Text(
                  _answerFor(question, index),
                  style: AppTextStyles.body(13),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.forest,
              size: 50,
            ),

            const SizedBox(height: 16),

            Text(
              _errorMessage ?? 'Unable to load profile.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(13),
            ),

            const SizedBox(height: 18),

            ElevatedButton(
              onPressed: _loadSkinProfile,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 590,
          ),
          child: RefreshIndicator(
            onRefresh: _loadSkinProfile,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'SKINSYNC / PERSONAL SKIN PROFILE',
                  style: AppTextStyles.label(10),
                ),

                const SizedBox(height: 14),

                Text(
                  'Your skin,\nyour story.',
                  style: AppTextStyles.display(35),
                ),

                const SizedBox(height: 13),

                Text(
                  'A personal overview of your '
                      'saved skincare information '
                      'and assessments.',
                  style: AppTextStyles.muted(14),
                ),

                const SizedBox(height: 27),

                _profileHeader(),

                _sectionTitle('Assessment overview'),

                _assessmentSummary(),

                if (_assessment != null) ...[
                  _sectionTitle('AI assessment report'),

                  _reportSummary(),

                  _sectionTitle(
                    'Your questionnaire answers',
                  ),

                  _questionnaireSection(),
                ],

                const SizedBox(height: 24),

                _card(
                  child: Text(
                    'SkinSync AI assessments are '
                        'for skincare information only. '
                        'They do not replace a clinician '
                        'or establish a medical diagnosis.',
                    style: AppTextStyles.muted(12),
                  ),
                ),

                const SizedBox(height: 23),

                if (_onboardingCompleted) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        AppRouter.go(
                          context,
                          9,
                          replace: true,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        AppColors.forest,
                        foregroundColor:
                        AppColors.paper,
                        padding:
                        const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                      child: const Text(
                        'Back to Home',
                      ),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(
                          '/screen/22',
                          arguments: {
                            'assessmentId':
                            _assessmentId,
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        AppColors.forest,
                        foregroundColor:
                        AppColors.paper,
                        padding:
                        const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                      child: const Text(
                        'Review assessment & setup',
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 32),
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
          'Skin profile',
          style: AppTextStyles.body(14),
        ),
      ),

      // Hidden while the initial assessment
      // has not been confirmed.
      bottomNavigationBar: null,

      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.forest,
        ),
      )
          : _errorMessage != null
          ? _buildError()
          : _buildContent(),
    );
  }
}
