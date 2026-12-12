
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'routine_editor_screen.dart';

class RoutineManagementScreen extends StatefulWidget {
  const RoutineManagementScreen({super.key});

  @override
  State<RoutineManagementScreen> createState() =>
      _RoutineManagementScreenState();
}

class _RoutineManagementScreenState
    extends State<RoutineManagementScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  final db = Supabase.instance.client;
  final search = TextEditingController();

  bool loading = true;
  bool authorized = false;
  String? error;
  String filter = 'All';

  List<Map<String, dynamic>> templates = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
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
          templates = [];
        });
        return;
      }

      final rows = await db
          .from('routine_templates')
          .select(
        'id,title,description,period,skin_type,'
            'is_published,created_at',
      )
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        authorized = true;
        templates = List<Map<String, dynamic>>.from(rows);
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

  List<Map<String, dynamic>> get visible {
    final query = search.text.trim().toLowerCase();

    return templates.where((item) {
      final published = item['is_published'] == true;
      final period = (item['period'] ?? '').toString();

      if (filter == 'Drafts' && published) return false;
      if (filter == 'Published' && !published) return false;

      if (filter == 'Morning' && period != 'Morning') {
        return false;
      }
      if (filter == 'Evening' && period != 'Evening') {
        return false;
      }

      return [
        item['title'],
        item['description'],
        item['skin_type'],
      ].join(' ').toLowerCase().contains(query);
    }).toList();
  }

  void notify(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> edit([Map<String, dynamic>? template]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RoutineEditorScreen(template: template),
      ),
    );

    if (result == true) await load();
  }

  Future<void> toggle(Map<String, dynamic> item) async {
    try {
      await db.from('routine_templates').update({
        'is_published': item['is_published'] != true,
      }).eq('id', item['id']);

      await load();
    } catch (e) {
      notify('Unable to update routine: $e');
    }
  }

  Future<void> delete(Map<String, dynamic> item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete routine template?'),
        content: Text(
          'Delete "${item['title']}" and all its steps?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    try {
      await db
          .from('routine_templates')
          .delete()
          .eq('id', item['id']);

      await load();
    } catch (e) {
      notify('Could not delete routine: $e');
    }
  }

  Widget routineCard(Map<String, dynamic> item) {
    final morning = item['period'] == 'Morning';
    final published = item['is_published'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE5ECE3),
                child: Icon(
                  morning
                      ? Icons.wb_sunny_outlined
                      : Icons.nightlight_outlined,
                  color: forest,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  (item['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 19,
                    color: forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${item['period']} • '
                '${item['skin_type'] ?? 'All skin types'}',
            style: const TextStyle(color: sage),
          ),
          if ((item['description'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              item['description'].toString(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, height: 1.5),
            ),
          ],
          const SizedBox(height: 12),
          Chip(
            label: Text(published ? 'Published' : 'Draft'),
            backgroundColor: published
                ? const Color(0xFFE1EBDF)
                : const Color(0xFFF1E6DC),
          ),
          const Divider(),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => edit(item),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit steps'),
                style: TextButton.styleFrom(
                  foregroundColor: forest,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: published ? 'Unpublish' : 'Publish',
                onPressed: () => toggle(item),
                icon: Icon(
                  published
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: forest,
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => delete(item),
                icon: const Icon(Icons.delete_outline, color: muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Routine Management'),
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
      floatingActionButton: authorized
          ? FloatingActionButton.extended(
        onPressed: () => edit(),
        backgroundColor: forest,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Routine'),
      )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(child: Text(error!))
          : !authorized
          ? const Center(
        child: Text('Administrator access required.'),
      )
          : RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding:
          const EdgeInsets.fromLTRB(22, 22, 22, 110),
          children: [
            const Text(
              'SKINSYNC / ROUTINE STUDIO',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                color: sage,
              ),
            ),
            const SizedBox(height: 17),
            const Text(
              'Design gentle\ndaily rituals.',
              style: TextStyle(
                fontSize: 38,
                color: forest,
                height: 1.13,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Create reusable morning and evening '
                  'skincare routine templates.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search routines...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              children: [
                'All',
                'Morning',
                'Evening',
                'Published',
                'Drafts',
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
              '${visible.length} routine templates',
              style: const TextStyle(
                fontSize: 16,
                color: forest,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 15),
            if (visible.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('No routines found.'),
                ),
              )
            else
              ...visible.map(routineCard),
          ],
        ),
      ),
    );
  }
}
