import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';

/// Real progress records. AI assessments, gallery photos, and journal entries
/// are distinct records and are never copied into each other automatically.
class ProgressDashboardScreen extends StatefulWidget {
  const ProgressDashboardScreen({super.key});

  @override
  State<ProgressDashboardScreen> createState() => _ProgressDashboardScreenState();
}

class _ProgressDashboardScreenState extends State<ProgressDashboardScreen>
    with WidgetsBindingObserver {
  final SupabaseClient _db = Supabase.instance.client;
  bool _busy = true;
  int? _photoCount;
  int? _journalCount;
  int? _analysisCount;
  DateTime? _latestAssessment;
  String? _latestSummary;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not yet';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _refresh() async {
    final user = _db.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() {
        _busy = false;
        _error = 'Please sign in to view your progress.';
      });
      return;
    }
    if (mounted) setState(() { _busy = true; _error = null; });
    final problems = <String>[];
    int? photos;
    int? journal;
    int? analyses;
    DateTime? lastDate;
    String? lastSummary;

    try {
      final records = await _db.from('user_photos')
          .select('id').eq('user_id', user.id);
      photos = records.length;
    } catch (e) {
      debugPrint('Progress photos query failed: $e');
      problems.add('Photos');
    }
    try {
      final records = await _db.from('journal_entries')
          .select('id').eq('user_id', user.id);
      journal = records.length;
    } catch (e) {
      debugPrint('Journal query failed: $e');
      problems.add('Journal');
    }
    try {
      final records = await _db.from('ai_assessments')
          .select('id,created_at,completed_at,report')
          .eq('user_id', user.id)
          .eq('status', 'completed')
          .order('created_at', ascending: false);
      analyses = records.length;
      if (records.isNotEmpty) {
        final latest = records.first;
        lastDate = DateTime.tryParse(
          (latest['completed_at'] ?? latest['created_at'])?.toString() ?? '',
        )?.toLocal();
        final report = latest['report'];
        if (report is Map && report['summary'] is String) {
          lastSummary = (report['summary'] as String).trim();
        }
      }
    } catch (e) {
      debugPrint('Assessments query failed: $e');
      problems.add('Assessments');
    }

    if (!mounted) return;
    setState(() {
      _busy = false;
      _photoCount = photos;
      _journalCount = journal;
      _analysisCount = analyses;
      _latestAssessment = lastDate;
      _latestSummary = lastSummary;
      _error = problems.isEmpty ? null
          : 'Could not refresh: ${problems.join(', ')}.';
    });
  }

  Future<void> _open(int route, {bool replace = false}) async {
    if (replace) {
      AppRouter.go(context, route, replace: true);
    } else {
      await Navigator.of(context).pushNamed('/screen/$route');
      if (mounted) _refresh();
    }
  }

  Widget _navItem(IconData icon, String label, int route,
      {bool selected = false}) {
    return Expanded(child: InkWell(
      onTap: () => _open(route, replace: true),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          color: selected ? AppColors.mist : Colors.transparent,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: selected ? AppColors.forest : AppColors.plum),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(
              color: selected ? AppColors.forest : AppColors.plum,
              fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    ));
  }

  Widget _navBar() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      decoration: const BoxDecoration(color: AppColors.paper,
          border: Border(top: BorderSide(color: AppColors.sand))),
      child: Row(children: [
        _navItem(Icons.home_outlined, 'Home', 9, selected: true),
        _navItem(Icons.center_focus_strong_outlined, 'Analyze', 16),
        _navItem(Icons.spa_outlined, 'Routine', 26),
        _navItem(Icons.shopping_bag_outlined, 'Products', 34),
        _navItem(Icons.person_outline, 'Profile', 10),
      ]),
    ),
  );

  Widget _counter(String label, String value, IconData icon) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(color: AppColors.paper,
          borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: AppColors.forest, size: 22),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(color: AppColors.sage,
            fontSize: 11, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(value, style: const TextStyle(
            fontFamily: 'serif', fontSize: 33, color: AppColors.forest)),
      ]),
    ));
  }

  Widget _shortcut(IconData icon, String title, String subtitle, int route) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        borderRadius: BorderRadius.circular(23),
        color: AppColors.paper,
        child: InkWell(
          onTap: () => _open(route),
          borderRadius: BorderRadius.circular(23),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: AppColors.mist,
                      borderRadius: BorderRadius.circular(16)),
                  child: Icon(icon, color: AppColors.forest, size: 25)),
              const SizedBox(width: 15),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: AppColors.ink,
                      fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 5),
                  Text(subtitle, style: const TextStyle(
                      color: AppColors.plum, fontSize: 12)),
                ],
              )),
              const Icon(Icons.chevron_right, color: AppColors.sage),
            ]),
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
        title: const Text('Progress Dashboard',
            style: TextStyle(color: AppColors.ink, fontSize: 18,
                fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.forest),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      // Exactly ONE bottom navigation bar on this screen.
      bottomNavigationBar: _navBar(),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.forest,
          child: _busy
              ? const Center(child: CircularProgressIndicator(
              color: AppColors.forest))
              : ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 25, 22, 35),
            children: [
              const Text('SKINSYNC / YOUR PROGRESS',
                  style: TextStyle(color: AppColors.sage,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1, fontSize: 12)),
              const SizedBox(height: 13),
              const Text('Small steps,\nvisible progress',
                  style: TextStyle(fontFamily: 'serif',
                      color: AppColors.forest, fontSize: 39,
                      height: 1.1)),
              const SizedBox(height: 11),
              const Text('Your assessments, photos and journal '
                  'are tracked separately.',
                  style: TextStyle(color: AppColors.plum, height: 1.4)),
              const SizedBox(height: 24),
              Row(children: [
                _counter('PROGRESS PHOTOS',
                    _photoCount?.toString() ?? '—',
                    Icons.photo_library_outlined),
                const SizedBox(width: 12),
                _counter('JOURNAL NOTES',
                    _journalCount?.toString() ?? '—',
                    Icons.menu_book_outlined),
              ]),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: AppColors.paper,
                    borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  const Icon(Icons.auto_awesome_outlined,
                      color: AppColors.forest),
                  const SizedBox(width: 13),
                  const Expanded(child: Text('Completed AI assessments',
                      style: TextStyle(color: AppColors.ink,
                          fontWeight: FontWeight.w600))),
                  Text(_analysisCount?.toString() ?? '—',
                      style: const TextStyle(fontFamily: 'serif',
                          fontSize: 27, color: AppColors.forest)),
                ]),
              ),
              const SizedBox(height: 15),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: AppColors.plum)),
                TextButton(onPressed: _refresh,
                    child: const Text('Retry loading')),
              ],
              if (_analysisCount != null && _analysisCount! > 0)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppColors.mist,
                      borderRadius: BorderRadius.circular(23)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('LATEST COMPLETED AI CHECK-IN',
                          style: TextStyle(color: AppColors.sage,
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text(_formatDate(_latestAssessment),
                          style: const TextStyle(
                            fontFamily: 'serif', fontSize: 25,
                            color: AppColors.forest,
                          )),
                      if (_latestSummary != null &&
                          _latestSummary!.isNotEmpty) ...[
                        const SizedBox(height: 9),
                        Text(_latestSummary!, maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.ink, height: 1.5)),
                      ],
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () => _open(25),
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: const Text('View analysis history'),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.forest),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 19),
              _shortcut(Icons.history, 'Analysis history',
                  'All completed AI skin reports', 25),
              _shortcut(Icons.add_a_photo_outlined,
                  'Upload progress photo',
                  'Save a dated photo only when you choose to', 49),
              _shortcut(Icons.photo_library_outlined,
                  'Progress gallery', 'View your saved progress photos', 50),
              _shortcut(Icons.compare_outlined,
                  'Compare before & after',
                  'Compare two progress photos', 51),
              _shortcut(Icons.timeline_outlined,
                  'Progress timeline',
                  'Explore your photo and journal history', 52),
              _shortcut(Icons.menu_book_outlined,
                  'Skincare journal', 'Record how your skin feels', 53),
              _shortcut(Icons.history_toggle_off_outlined,
                  'Skincare history', 'See all your past records', 56),
              const SizedBox(height: 6),
              const Text('AI observations are not a medical diagnosis. '
                  'A new assessment does not automatically add '
                  'its photo to your progress gallery.',
                  style: TextStyle(color: AppColors.plum,
                      fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      ))),
    );
  }
}
