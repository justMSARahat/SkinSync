
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ContentManagementScreen extends StatefulWidget {
  const ContentManagementScreen({super.key});

  @override
  State<ContentManagementScreen> createState() =>
      _ContentManagementScreenState();
}

class _ContentManagementScreenState
    extends State<ContentManagementScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  final db = Supabase.instance.client;
  final search = TextEditingController();

  List<Map<String, dynamic>> articles = [];
  List<Map<String, dynamic>> categories = [];

  bool loading = true;
  bool authorized = false;
  String? error;
  String filter = 'All';
  String categoryFilter = 'all';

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
          articles = [];
        });
        return;
      }

      final articleRows = await db
          .from('articles')
          .select(
        'id,title,summary,body,category_id,'
            'cover_image_path,is_published,created_at,updated_at',
      )
          .order('updated_at', ascending: false);

      final categoryRows = await db
          .from('article_categories')
          .select('id,name')
          .order('name');

      if (!mounted) return;

      setState(() {
        authorized = true;
        articles = List<Map<String, dynamic>>.from(articleRows);
        categories = List<Map<String, dynamic>>.from(categoryRows);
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

  String categoryName(dynamic id) {
    for (final category in categories) {
      if (category['id'] == id) {
        return category['name'].toString();
      }
    }
    return 'Uncategorized';
  }

  List<Map<String, dynamic>> get visible {
    final query = search.text.toLowerCase().trim();

    return articles.where((item) {
      final published = item['is_published'] == true;

      if (filter == 'Published' && !published) return false;
      if (filter == 'Drafts' && published) return false;

      if (categoryFilter != 'all' &&
          item['category_id'] != categoryFilter) {
        return false;
      }

      return [
        item['title'],
        item['summary'],
        item['body'],
      ].join(' ').toLowerCase().contains(query);
    }).toList();
  }

  void notify(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> openEditor([
    Map<String, dynamic>? article,
  ]) async {
    // Screen 73 must read ModalRoute.settings.arguments
    // to populate the editor when editing an article.
    final changed = await Navigator.pushNamed(
      context,
      '/screen/73',
      arguments: article,
    );

    if (changed == true) {
      await load();
    } else if (mounted) {
      // Also refresh when returning from an editor that
      // doesn't yet return a success value.
      await load();
    }
  }

  Future<void> togglePublished(
      Map<String, dynamic> article,
      ) async {
    try {
      final next = article['is_published'] != true;

      await db.from('articles').update({
        'is_published': next,
        'updated_at': DateTime.now()
            .toUtc()
            .toIso8601String(),
      }).eq('id', article['id']);

      notify(next ? 'Article published' : 'Article unpublished');
      await load();
    } catch (e) {
      notify('Could not update article: $e');
    }
  }

  Future<void> deleteArticle(
      Map<String, dynamic> article,
      ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete article?'),
        content: Text(
          'Permanently delete "${article['title']}"? '
              'This also removes associated saved-article bookmarks.',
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
          .from('articles')
          .delete()
          .eq('id', article['id']);

      notify('Article deleted');
      await load();
    } catch (e) {
      notify('Could not delete article: $e');
    }
  }

  Widget articleCard(Map<String, dynamic> article) {
    final published = article['is_published'] == true;
    final title = (article['title'] ?? '').toString();
    final summary = (article['summary'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(21),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_stories_outlined,
                color: sage,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  categoryName(article['category_id'])
                      .toUpperCase(),
                  style: const TextStyle(
                    color: sage,
                    fontSize: 11,
                    letterSpacing: 1,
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
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(
              color: forest,
              fontSize: 21,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: muted,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 13),
          const Divider(),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => openEditor(article),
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
                      : Icons.publish_outlined,
                  color: forest,
                ),
                onPressed: () => togglePublished(article),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(
                  Icons.delete_outline,
                  color: muted,
                ),
                onPressed: () => deleteArticle(article),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget statCard(String label, int count) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: const TextStyle(
                color: forest,
                fontSize: 29,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final publishedCount =
        articles.where((a) => a['is_published'] == true).length;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Content Management'),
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
        onPressed: () => openEditor(),
        backgroundColor: forest,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Article'),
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
        child: Text('Administrator access required.'),
      )
          : RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding:
          const EdgeInsets.fromLTRB(22, 22, 22, 110),
          children: [
            const Text(
              'SKINSYNC / CONTENT STUDIO',
              style: TextStyle(
                color: sage,
                fontSize: 11,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 17),
            const Text(
              'Share knowledge.\nInspire care.',
              style: TextStyle(
                color: forest,
                fontSize: 37,
                height: 1.12,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Create thoughtful skincare education '
                  'and organize the article library.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                statCard(
                  'Total articles',
                  articles.length,
                ),
                const SizedBox(width: 12),
                statCard(
                  'Published',
                  publishedCount,
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search articles...',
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
                    (label) => ChoiceChip(
                  label: Text(label),
                  selected: filter == label,
                  onSelected: (_) =>
                      setState(() => filter = label),
                ),
              )
                  .toList(),
            ),
            const SizedBox(height: 13),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              decoration: BoxDecoration(
                color: paper,
                borderRadius: BorderRadius.circular(16),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: categoryFilter,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: 'all',
                      child: Text('All categories'),
                    ),
                    ...categories.map(
                          (category) => DropdownMenuItem(
                        value: category['id'].toString(),
                        child: Text(
                          category['name'].toString(),
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(
                            () => categoryFilter = value,
                      );
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              '${visible.length} articles',
              style: const TextStyle(
                color: forest,
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 15),
            if (visible.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text('No articles found.'),
                ),
              )
            else
              ...visible.map(articleCard),
          ],
        ),
      ),
    );
  }
}
