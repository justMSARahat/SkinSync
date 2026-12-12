
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ingredient_editor_screen.dart';

class IngredientManagementScreen extends StatefulWidget {
  const IngredientManagementScreen({super.key});

  @override
  State<IngredientManagementScreen> createState() =>
      _IngredientManagementScreenState();
}

class _IngredientManagementScreenState
    extends State<IngredientManagementScreen> {
  final db = Supabase.instance.client;
  final searchController = TextEditingController();

  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  bool loading = true;
  bool authorized = false;
  String? error;
  String filter = 'All';

  List<Map<String, dynamic>> ingredients = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    searchController.dispose();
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
      if (db.auth.currentUser == null) {
        throw StateError('Please sign in first.');
      }

      final admin = await db.rpc('skinsync_is_admin');

      if (admin != true) {
        if (!mounted) return;
        setState(() {
          authorized = false;
          loading = false;
          ingredients = [];
        });
        return;
      }

      final result = await db
          .from('ingredients')
          .select(
        'id,name,description,benefits,cautions,is_published',
      )
          .order('name');

      if (!mounted) return;
      setState(() {
        authorized = true;
        ingredients = List<Map<String, dynamic>>.from(result);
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
    final search = searchController.text.trim().toLowerCase();

    return ingredients.where((item) {
      final published = item['is_published'] == true;

      if (filter == 'Published' && !published) return false;
      if (filter == 'Drafts' && published) return false;

      final content = [
        item['name'],
        item['description'],
        item['benefits'],
      ].join(' ').toLowerCase();

      return content.contains(search);
    }).toList();
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> edit([Map<String, dynamic>? item]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => IngredientEditorScreen(ingredient: item),
      ),
    );

    if (changed == true) await load();
  }

  Future<void> toggle(Map<String, dynamic> item) async {
    try {
      await db.from('ingredients').update({
        'is_published': item['is_published'] != true,
      }).eq('id', item['id']);

      await load();
    } catch (e) {
      message('Unable to update: $e');
    }
  }

  Future<void> remove(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete ingredient?'),
        content: Text(
          'Delete "${item['name']}"? '
              'Its product-ingredient associations will also be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await db
          .from('ingredients')
          .delete()
          .eq('id', item['id']);

      message('Ingredient deleted');
      await load();
    } catch (e) {
      message('Unable to delete: $e');
    }
  }

  Widget ingredientCard(Map<String, dynamic> item) {
    final published = item['is_published'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              const CircleAvatar(
                backgroundColor: Color(0xFFE4EBE2),
                child: Icon(Icons.science_outlined, color: forest),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  (item['name'] ?? '').toString(),
                  style: const TextStyle(
                    color: forest,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Chip(
                backgroundColor: published
                    ? const Color(0xFFE1EBDF)
                    : const Color(0xFFF1E6DC),
                label: Text(
                  published ? 'Published' : 'Draft',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          if ((item['description'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item['description'].toString(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, height: 1.5),
            ),
          ],
          if ((item['benefits'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Benefits: ${item['benefits']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: forest,
                fontSize: 12,
              ),
            ),
          ],
          const Divider(height: 25),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => edit(item),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  foregroundColor: forest,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: published ? 'Unpublish' : 'Publish',
                icon: Icon(
                  published
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: forest,
                ),
                onPressed: () => toggle(item),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, color: muted),
                onPressed: () => remove(item),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final publishedCount =
        ingredients.where((e) => e['is_published'] == true).length;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Ingredient Management'),
        centerTitle: true,
        foregroundColor: forest,
        backgroundColor: cream,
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
        label: const Text('Add Ingredient'),
      )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(error!, textAlign: TextAlign.center),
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
          padding:
          const EdgeInsets.fromLTRB(22, 22, 22, 110),
          children: [
            const Text(
              'SKINSYNC / INGREDIENT LIBRARY',
              style: TextStyle(
                color: sage,
                fontSize: 11,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Understand every\ningredient.',
              style: TextStyle(
                fontSize: 37,
                height: 1.13,
                color: forest,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Maintain a thoughtful, evidence-aware '
                  'skincare ingredient library.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: _IngredientStat(
                    label: 'Ingredients',
                    value: '${ingredients.length}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IngredientStat(
                    label: 'Published',
                    value: '$publishedCount',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search ingredients...',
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
              spacing: 8,
              children: ['All', 'Published', 'Drafts']
                  .map(
                    (value) => ChoiceChip(
                  label: Text(value),
                  selected: filter == value,
                  onSelected: (_) =>
                      setState(() => filter = value),
                ),
              )
                  .toList(),
            ),
            const SizedBox(height: 20),
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: Text('No ingredients found.'),
                ),
              )
            else
              ...visible.map(ingredientCard),
          ],
        ),
      ),
    );
  }
}

class _IngredientStat extends StatelessWidget {
  const _IngredientStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F4),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              color: Color(0xFF2D4A3E),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF886F6D),
            ),
          ),
        ],
      ),
    );
  }
}
