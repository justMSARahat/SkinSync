
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnalysisMonitoringScreen extends StatefulWidget {
  const AnalysisMonitoringScreen({super.key});

  @override
  State<AnalysisMonitoringScreen> createState() =>
      _AnalysisMonitoringScreenState();
}

class _AnalysisMonitoringScreenState
    extends State<AnalysisMonitoringScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  final db = Supabase.instance.client;

  bool loading = true;
  bool authorized = false;
  String? error;
  String filter = 'All';

  List<Map<String, dynamic>> results = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final admin = await db.rpc('skinsync_is_admin');

      if (admin != true) {
        if (!mounted) return;
        setState(() {
          authorized = false;
          loading = false;
          results = [];
        });
        return;
      }

      // Existing RLS may restrict this to records belonging
      // to the authenticated user. Never claim it is a
      // complete system-wide monitoring dataset.
      final rows = await db
          .from('skin_analysis_results')
          .select(
        'id,created_at,skin_score,summary,model_version',
      )
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;

      setState(() {
        results = List<Map<String, dynamic>>.from(rows);
        authorized = true;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  DateTime? dateOf(Map<String, dynamic> item) {
    return DateTime.tryParse(
      (item['created_at'] ?? '').toString(),
    )?.toLocal();
  }

  String formatDate(dynamic value) {
    final date = DateTime.tryParse(
      value?.toString() ?? '',
    )?.toLocal();

    if (date == null) return 'Date unknown';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  List<Map<String, dynamic>> get filtered {
    final now = DateTime.now();

    return results.where((item) {
      final date = dateOf(item);

      if (filter == 'Today') {
        return date != null &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }

      if (filter == '7 Days') {
        return date != null &&
            !date.isBefore(
              now.subtract(const Duration(days: 7)),
            );
      }

      return true;
    }).toList();
  }

  Widget stat(
      String label,
      String value,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: sage),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 27,
                color: forest,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget resultCard(Map<String, dynamic> result) {
    final summary =
    (result['summary'] ?? '').toString();

    final model =
    (result['model_version'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFE4EBE2),
                child: Icon(
                  Icons.analytics_outlined,
                  color: forest,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Skin analysis record',
                  style: TextStyle(
                    color: forest,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
              const Icon(
                Icons.check_circle_outline,
                color: sage,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            formatDate(result['created_at']),
            style: const TextStyle(
              fontSize: 12,
              color: muted,
            ),
          ),
          if (model.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Model: $model',
              style: const TextStyle(
                color: sage,
                fontSize: 12,
              ),
            ),
          ],
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              summary,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: forest,
                height: 1.5,
              ),
            ),
          ],
          if (result['skin_score'] != null) ...[
            const SizedBox(height: 12),
            Text(
              'Stored score: ${result['skin_score']}',
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = filtered.where((record) {
      final date = dateOf(record);
      final now = DateTime.now();

      return date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).length;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Analysis Monitoring'),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: forest,
        actions: [
          IconButton(
            onPressed: load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: load,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      )
          : !authorized
          ? const Center(
        child: Text(
          'Administrator access required.',
        ),
      )
          : RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            22, 22, 22, 40,
          ),
          children: [
            const Text(
              'SKINSYNC / AI OPERATIONS',
              style: TextStyle(
                color: sage,
                fontSize: 11,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Observe your\nAI insights.',
              style: TextStyle(
                fontSize: 38,
                color: forest,
                height: 1.14,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Review available saved analysis '
                  'records without exposing private photos.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                stat(
                  'Visible records',
                  '${results.length}',
                  Icons.analytics_outlined,
                ),
                const SizedBox(width: 12),
                stat(
                  'Today in selection',
                  '$today',
                  Icons.today_outlined,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: paper,
                borderRadius:
                BorderRadius.circular(18),
              ),
              child: const Text(
                'Privacy note: these are only the '
                    'records accessible to the current '
                    'session under Supabase RLS. '
                    'This is not a complete system-wide '
                    'analytics report or live Gemini status.',
                style: TextStyle(
                  color: muted,
                  height: 1.5,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 19),
            Wrap(
              spacing: 8,
              children: [
                'All',
                'Today',
                '7 Days',
              ].map((value) {
                return ChoiceChip(
                  label: Text(value),
                  selected: filter == value,
                  onSelected: (_) =>
                      setState(() => filter = value),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text(
              '${filtered.length} matching records',
              style: const TextStyle(
                fontSize: 17,
                color: forest,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 13),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius:
                  BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.analytics_outlined,
                      size: 40,
                      color: sage,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No accessible analysis records',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...filtered.map(resultCard),
          ],
        ),
      ),
    );
  }
}
