
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class SkinConcernsScreen extends StatefulWidget {
  const SkinConcernsScreen({super.key});

  @override
  State<SkinConcernsScreen> createState() =>
      _SkinConcernsScreenState();
}

class _SkinConcernsScreenState
    extends State<SkinConcernsScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  bool _initialized = false;
  bool _isLoading = true;
  bool _onboardingComplete = false;

  String? _assessmentId;
  String? _errorMessage;
  String? _doctorGuidance;

  Map<String, dynamic>? _assessment;

  List<dynamic> _observations = [];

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
      final id =
      arguments['assessmentId']?.toString();

      if (id != null && id.isNotEmpty) {
        _assessmentId = id;
      }
    }

    _loadConcerns();
  }

  Future<void> _loadConcerns() async {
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
        _errorMessage = 'Please sign in first.';
      });

      return;
    }

    try {
      Map<String, dynamic>? assessment;

      if (_assessmentId != null) {
        assessment = await _supabase
            .from('ai_assessments')
            .select(
          'id, status, observations, report, '
              'created_at, completed_at',
        )
            .eq('id', _assessmentId!)
            .eq('user_id', user.id)
            .maybeSingle();
      } else {
        assessment = await _supabase
            .from('ai_assessments')
            .select(
          'id, status, observations, report, '
              'created_at, completed_at',
        )
            .eq('user_id', user.id)
            .eq('status', 'completed')
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
      }

      if (assessment == null) {
        throw StateError(
          'No saved skin assessment was found.',
        );
      }

      if (assessment['status'] != 'completed') {
        throw StateError(
          'Your final assessment is not ready yet.',
        );
      }

      final id = assessment['id'].toString();

      final plan = await _supabase
          .from('assessment_plan_suggestions')
          .select('doctor_guidance')
          .eq('assessment_id', id)
          .eq('user_id', user.id)
          .maybeSingle();

      final profile = await _supabase
          .from('profiles')
          .select('onboarding_completed_at')
          .eq('id', user.id)
          .maybeSingle();

      final observations =
      assessment['observations'];

      if (!mounted) return;

      setState(() {
        _assessment = assessment;
        _assessmentId = id;

        _observations = observations is List
            ? List<dynamic>.from(observations)
            : [];

        _doctorGuidance =
            plan?['doctor_guidance']?.toString();

        _onboardingComplete =
            profile?['onboarding_completed_at'] != null;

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

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  String _displayKey(String key) {
    final result = key.replaceAll('_', ' ').trim();

    if (result.isEmpty) return 'Observation';

    return result[0].toUpperCase() +
        result.substring(1);
  }

  String _displayValue(dynamic value) {
    if (value == null) return 'Not provided';

    if (value is List) {
      return value
          .map((item) => '• ${_displayValue(item)}')
          .join('\n');
    }

    if (value is Map) {
      return value.entries
          .map(
            (entry) =>
        '${_displayKey(entry.key.toString())}: '
            '${_displayValue(entry.value)}',
      )
          .join('\n');
    }

    return value.toString();
  }

  String _observationTitle(dynamic observation) {
    final map = _asMap(observation);

    if (map.isEmpty) {
      return 'Skin observation';
    }

    for (final key in [
      'title',
      'label',
      'name',
      'concern',
      'type',
    ]) {
      final value = map[key]?.toString().trim();

      if (value != null && value.isNotEmpty) {
        return _displayKey(value);
      }
    }

    return 'Skin observation';
  }

  String _observationDescription(
      dynamic observation,
      ) {
    final map = _asMap(observation);

    if (map.isEmpty) {
      return _displayValue(observation);
    }

    for (final key in [
      'description',
      'observation',
      'details',
      'evidence',
      'note',
    ]) {
      final value = map[key];

      if (value != null &&
          value.toString().trim().isNotEmpty) {
        return _displayValue(value);
      }
    }

    return _displayValue(map);
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(
      value?.toString() ?? '',
    )?.toLocal();

    if (date == null) {
      return 'Saved assessment';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _buildCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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

  Widget _buildObservationCard(
      dynamic observation,
      int index,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _buildCard(
        child: Row(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.mist,
                borderRadius:
                BorderRadius.circular(13),
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: AppTextStyles.label(14)
                      .copyWith(
                    color: AppColors.forest,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    _observationTitle(observation),
                    style: AppTextStyles.body(15)
                        .copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 9),

                  Text(
                    _observationDescription(
                      observation,
                    ),
                    style: AppTextStyles.muted(13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfessionalGuidance() {
    final guidance =
        _doctorGuidance?.trim() ?? '';

    return _buildCard(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                color: AppColors.forest,
                size: 25,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  'Professional care guidance',
                  style: AppTextStyles.label(14),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            guidance.isNotEmpty
                ? guidance
                : 'No specific professional-care '
                'guidance was saved with this '
                'assessment. If you have '
                'painful, changing, persistent, '
                'or worrying skin symptoms, '
                'consult a qualified clinician.',
            style: AppTextStyles.body(13),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyObservations() {
    return _buildCard(
      child: Column(
        children: [
          const Icon(
            Icons.visibility_off_outlined,
            color: AppColors.forest,
            size: 43,
          ),

          const SizedBox(height: 14),

          Text(
            'No observations recorded',
            style: AppTextStyles.body(15),
          ),

          const SizedBox(height: 8),

          Text(
            'This assessment does not contain '
                'saved photo observations.',
            textAlign: TextAlign.center,
            style: AppTextStyles.muted(12),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 52,
              color: AppColors.forest,
            ),

            const SizedBox(height: 15),

            Text(
              _errorMessage ??
                  'Unable to load assessment.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(13),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _loadConcerns,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  void _openSkinProfile() {
    Navigator.of(context).pushNamed(
      '/screen/24',
      arguments: {
        'assessmentId': _assessmentId,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,

      // Hidden throughout initial onboarding.
      bottomNavigationBar: null,

      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Skin observations',
          style: AppTextStyles.body(14),
        ),
      ),

      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.forest,
        ),
      )
          : _errorMessage != null
          ? _buildError()
          : SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
            const BoxConstraints(
              maxWidth: 570,
            ),
            child: RefreshIndicator(
              onRefresh: _loadConcerns,
              child: ListView(
                padding:
                const EdgeInsets.all(24),
                children: [
                  Text(
                    'SKINSYNC / SKIN STUDIO',
                    style:
                    AppTextStyles.label(10),
                  ),

                  const SizedBox(height: 15),

                  Text(
                    'Understanding your skin',
                    style:
                    AppTextStyles.display(33),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    _formatDate(
                      _assessment?[
                      'completed_at'] ??
                          _assessment?[
                          'created_at'],
                    ),
                    style:
                    AppTextStyles.muted(12),
                  ),

                  const SizedBox(height: 18),

                  Text(
                    'These are preliminary '
                        'observations from your '
                        'saved AI skin assessment.',
                    style:
                    AppTextStyles.muted(14),
                  ),

                  const SizedBox(height: 28),

                  if (_observations.isEmpty)
                    _buildEmptyObservations()
                  else
                    ..._observations
                        .asMap()
                        .entries
                        .map(
                          (entry) =>
                          _buildObservationCard(
                            entry.value,
                            entry.key,
                          ),
                    ),

                  const SizedBox(height: 18),

                  _buildProfessionalGuidance(),

                  const SizedBox(height: 23),

                  _buildCard(
                    child: Text(
                      'SkinSync provides '
                          'AI-assisted skincare '
                          'information, not medical '
                          'diagnoses. A photo alone '
                          'cannot reliably establish '
                          'a skin condition.',
                      style:
                      AppTextStyles.muted(12),
                    ),
                  ),

                  const SizedBox(height: 27),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                      _openSkinProfile,
                      style:
                      ElevatedButton.styleFrom(
                        backgroundColor:
                        AppColors.forest,
                        foregroundColor:
                        AppColors.paper,
                        padding:
                        const EdgeInsets
                            .symmetric(
                          vertical: 16,
                        ),
                      ),
                      child: const Text(
                        'View my skin profile',
                      ),
                    ),
                  ),

                  if (_onboardingComplete) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        AppRouter.go(
                          context,
                          9,
                          replace: true,
                        );
                      },
                      child: const Text(
                        'Return to Home',
                      ),
                    ),
                  ],

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
