import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef Json = Map<String, dynamic>;

final _db = Supabase.instance.client;

const _background = Color(0xFFE8DCCB);
const _paper = Color(0xFFFAF7F2);
const _forest = Color(0xFF304D40);
const _muted = Color(0xFF716B65);
const _bucket = 'skinsync-history-images';

Json _map(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return {};
}

List<Json> _maps(dynamic value) {
  if (value is! List) return [];
  return value.whereType<Map>().map((item) => _map(item)).toList();
}

String _text(dynamic value) {
  return value is String ? value.trim() : '';
}

String _score(Json row) {
  final value = _map(row['report'])['ai_skin_score'];
  if (value is int && value >= 0 && value <= 100) {
    return '$value/100';
  }
  return 'No saved score';
}

String _date(BuildContext context, Json row) {
  final value = row['completed_at'] ?? row['created_at'];
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'Date unavailable';

  final local = MaterialLocalizations.of(context);
  final day = local.formatMediumDate(date);
  final time = local.formatTimeOfDay(TimeOfDay.fromDateTime(date));
  return '$day · $time';
}

class AnalysisHistoryScreen extends StatefulWidget {
  const AnalysisHistoryScreen({super.key});

  @override
  State<AnalysisHistoryScreen> createState() => _AnalysisHistoryScreenState();
}

class _AnalysisHistoryScreenState extends State<AnalysisHistoryScreen> {
  late Future<List<Json>> _history;

  @override
  void initState() {
    super.initState();
    _history = _load();
  }

  Future<List<Json>> _load() async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to see your analysis history.');
    }

    return await _db
        .from('ai_assessments')
        .select(
      'id,created_at,completed_at,model_name,history_image_path,'
          'observations,questions,answers,report',
    )
        .eq('user_id', user.id)
        .eq('status', 'completed')
        .order('completed_at', ascending: false, nullsFirst: false)
        .order('created_at', ascending: false);
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _history = request);
    try {
      await request;
    } catch (error) {
      // FutureBuilder displays the retry button.
      debugPrint('Analysis history refresh failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Analysis history'),
        backgroundColor: _background,
        foregroundColor: _forest,
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Json>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your analysis history.'),
                  TextButton(onPressed: _refresh, child: const Text('Retry')),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: rows.isEmpty ? 1 : rows.length,
              itemBuilder: (context, index) {
                if (rows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: Text('No completed analyses yet.')),
                  );
                }

                final row = rows[index];
                final summary = _text(_map(row['report'])['summary']);

                return Card(
                  key: ValueKey(row['id']),
                  color: _paper,
                  clipBehavior: Clip.antiAlias,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HistoryPhoto(path: _text(row['history_image_path'])),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _date(context, row),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'AI skin score · ${_score(row)}',
                              style: const TextStyle(
                                color: _forest,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (summary.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          child: const Text('View full analysis →'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => _ReportScreen(row: row),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _HistoryPhoto extends StatefulWidget {
  const _HistoryPhoto({required this.path, this.large = false});

  final String path;
  final bool large;

  @override
  State<_HistoryPhoto> createState() => _HistoryPhotoState();
}

class _HistoryPhotoState extends State<_HistoryPhoto> {
  Future<String>? _url;

  @override
  void initState() {
    super.initState();
    _loadUrl();
  }

  @override
  void didUpdateWidget(covariant _HistoryPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _loadUrl();
  }

  void _loadUrl() {
    _url = widget.path.isEmpty
        ? null
        : _db.storage.from(_bucket).createSignedUrl(widget.path, 600);
  }

  Widget _retry() {
    return Center(
      child: TextButton.icon(
        icon: const Icon(Icons.refresh),
        label: const Text('Reload photo'),
        onPressed: () => setState(_loadUrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.path.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'No photo was saved with this analysis.',
          style: TextStyle(color: _muted),
        ),
      );
    }

    return SizedBox(
      height: widget.large ? 340 : 205,
      child: FutureBuilder<String>(
        future: _url,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _retry();
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return Image.network(
            snapshot.data!,
            width: double.infinity,
            fit: widget.large ? BoxFit.contain : BoxFit.cover,
            semanticLabel: 'Photo used for this skin analysis',
            errorBuilder: (_, __, ___) => _retry(),
          );
        },
      ),
    );
  }
}

class _ReportScreen extends StatefulWidget {
  const _ReportScreen({required this.row});

  final Json row;

  @override
  State<_ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<_ReportScreen> {
  late Future<Json?> _plan;

  @override
  void initState() {
    super.initState();
    _plan = _loadPlan();
  }

  Future<Json?> _loadPlan() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in to load the saved plan.');

    return await _db
        .from('assessment_plan_suggestions')
        .select('morning_steps,evening_steps,doctor_guidance')
        .eq('assessment_id', widget.row['id'])
        .eq('user_id', uid)
        .maybeSingle();
  }

  Widget _section(String title, String body) {
    if (body.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _forest,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(body),
        ],
      ),
    );
  }

  String _steps(dynamic raw) {
    final names = _maps(raw)
        .map((step) => _text(step['name']))
        .where((name) => name.isNotEmpty)
        .toList();

    return [
      for (var i = 0; i < names.length; i++) '${i + 1}. ${names[i]}',
    ].join('\n');
  }

  String _answer(Json question, Json answers) {
    final raw = answers[question['id']];
    if (raw == null) return 'No saved answer';

    final labels = {
      for (final option in _maps(question['options']))
        option['value'].toString(): _text(option['label']),
    };

    final values = raw is List ? raw : [raw];
    return values.map((v) => labels[v.toString()] ?? v.toString()).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final report = _map(row['report']);
    final answers = _map(row['answers']);

    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        title: const Text('Your skin analysis'),
        backgroundColor: _paper,
        foregroundColor: _forest,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 32),
        children: [
          _HistoryPhoto(path: _text(row['history_image_path']), large: true),
          const SizedBox(height: 16),
          Text(
            _date(context, row),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          _section('AI skin comfort score', _score(row)),
          _section('Summary', _text(report['summary'])),
          _section('Observation summary', _text(report['observations_summary'])),
          for (final item in _maps(row['observations']))
            _section(_text(item['title']), _text(item['description'])),
          _section('Your skin needs', _text(report['user_needs'])),
          _section('Cautions', _text(report['cautions'])),
          for (final question in _maps(row['questions']))
            _section(_text(question['question']), _answer(question, answers)),
          FutureBuilder<Json?>(
            future: _plan,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => setState(() => _plan = _loadPlan()),
                  child: const Text('Retry loading suggested routines'),
                );
              }

              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                );
              }

              final plan = snapshot.data;
              if (plan == null) return _section('Routine', 'No plan saved.');

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _section('Morning routine', _steps(plan['morning_steps'])),
                  _section('Evening routine', _steps(plan['evening_steps'])),
                  _section('Care guidance', _text(plan['doctor_guidance'])),
                ],
              );
            },
          ),
          _section('Analysis model', _text(row['model_name'])),
        ],
      ),
    );
  }
}