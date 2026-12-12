
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ArticleEditorScreen extends StatefulWidget {
  const ArticleEditorScreen({super.key});

  @override
  State<ArticleEditorScreen> createState() =>
      _ArticleEditorScreenState();
}

class _ArticleEditorScreenState extends State<ArticleEditorScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  final db = Supabase.instance.client;

  final titleController = TextEditingController();
  final summaryController = TextEditingController();
  final bodyController = TextEditingController();
  final coverController = TextEditingController();

  List<Map<String, dynamic>> categories = [];
  Map<String, dynamic>? article;

  String? categoryId;
  bool published = false;
  bool loading = true;
  bool authorized = false;
  bool saving = false;
  bool initialized = false;
  String? error;

  bool get editing => article != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (initialized) return;
    initialized = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map<String, dynamic>) {
      article = arguments;
      titleController.text =
          (arguments['title'] ?? '').toString();
      summaryController.text =
          (arguments['summary'] ?? '').toString();
      bodyController.text =
          (arguments['body'] ?? '').toString();
      coverController.text =
          (arguments['cover_image_path'] ?? '').toString();
      categoryId = arguments['category_id']?.toString();
      published = arguments['is_published'] == true;
    }

    initialize();
  }

  Future<void> initialize() async {
    try {
      final admin = await db.rpc('skinsync_is_admin');

      if (admin != true) {
        if (!mounted) return;
        setState(() {
          authorized = false;
          loading = false;
        });
        return;
      }

      final rows = await db
          .from('article_categories')
          .select('id,name')
          .order('name');

      if (!mounted) return;

      setState(() {
        categories = List<Map<String, dynamic>>.from(rows);
        authorized = true;
        loading = false;

        if (!categories.any(
              (item) => item['id'].toString() == categoryId,
        )) {
          categoryId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    summaryController.dispose();
    bodyController.dispose();
    coverController.dispose();
    super.dispose();
  }

  void notify(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> save({bool? publishAs}) async {
    if (saving || !authorized) return;

    final title = titleController.text.trim();
    final body = bodyController.text.trim();
    final cover = coverController.text.trim();

    if (title.isEmpty || body.isEmpty) {
      notify('Article title and content are required.');
      return;
    }

    if (cover.contains('://') &&
        !cover.startsWith('https://')) {
      notify('Use a valid HTTPS cover image URL.');
      return;
    }

    setState(() => saving = true);

    try {
      final data = <String, dynamic>{
        'title': title,
        'summary': summaryController.text.trim().isEmpty
            ? null
            : summaryController.text.trim(),
        'body': body,
        'category_id': categoryId,
        'cover_image_path': cover.isEmpty ? null : cover,
        'is_published': publishAs ?? published,
        'updated_at': DateTime.now()
            .toUtc()
            .toIso8601String(),
      };

      if (editing) {
        await db
            .from('articles')
            .update(data)
            .eq('id', article!['id']);
      } else {
        await db.from('articles').insert(data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      notify('Unable to save article: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void previewArticle() {
    if (titleController.text.trim().isEmpty) {
      notify('Enter an article title first.');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: cream,
          appBar: AppBar(
            title: const Text('Article Preview'),
            backgroundColor: cream,
            foregroundColor: forest,
          ),
          body: ListView(
            padding: const EdgeInsets.all(23),
            children: [
              const Text(
                'SKINSYNC / EDUCATION',
                style: TextStyle(
                  color: sage,
                  letterSpacing: 1.1,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                titleController.text.trim(),
                style: const TextStyle(
                  color: forest,
                  fontSize: 36,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                summaryController.text.trim(),
                style: const TextStyle(
                  color: muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SelectableText(
                  bodyController.text.trim(),
                  style: const TextStyle(
                    color: forest,
                    height: 1.7,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget field(
      String label,
      TextEditingController controller, {
        int lines = 1,
        String hint = '',
        int? maxLength,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: forest,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          maxLines: lines,
          maxLength: maxLength,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: paper,
            contentPadding: const EdgeInsets.all(17),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: Text(editing ? 'Edit Article' : 'Article Editor'),
        backgroundColor: cream,
        foregroundColor: forest,
        centerTitle: true,
        actions: [
          if (authorized)
            IconButton(
              tooltip: 'Preview',
              onPressed: previewArticle,
              icon: const Icon(Icons.visibility_outlined),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(child: Text(error!))
          : !authorized
          ? const Center(
        child: Text('Administrator access required.'),
      )
          : ListView(
        padding: const EdgeInsets.fromLTRB(
          22, 20, 22, 42,
        ),
        children: [
          const Text(
            'SKINSYNC / CONTENT EDITOR',
            style: TextStyle(
              color: sage,
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            editing
                ? 'Refine your\nstory.'
                : 'Create something\nmeaningful.',
            style: const TextStyle(
              fontSize: 38,
              color: forest,
              height: 1.14,
            ),
          ),
          const SizedBox(height: 24),
          field(
            'Article title *',
            titleController,
            hint: 'Example: Understanding Skin Hydration',
            maxLength: 160,
          ),
          const SizedBox(height: 18),
          const Text(
            'Article category',
            style: TextStyle(
              color: forest,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 9),
          DropdownButtonFormField<String>(
            value: categoryId,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: paper,
              border: OutlineInputBorder(
                borderRadius:
                BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('Uncategorized'),
              ),
              ...categories.map(
                    (category) => DropdownMenuItem<String>(
                  value: category['id'].toString(),
                  child: Text(
                    category['name'].toString(),
                  ),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => categoryId = value);
            },
          ),
          const SizedBox(height: 18),
          field(
            'Short summary',
            summaryController,
            lines: 3,
            maxLength: 500,
            hint: 'Introduce the article...',
          ),
          const SizedBox(height: 18),
          field(
            'Cover image path or HTTPS URL',
            coverController,
            hint: 'Optional image URL',
          ),
          const SizedBox(height: 18),
          field(
            'Article content *',
            bodyController,
            lines: 13,
            hint: 'Write the full educational article...',
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SwitchListTile(
              title: const Text('Publish article'),
              subtitle: const Text(
                'Make this article visible to readers.',
              ),
              value: published,
              activeColor: forest,
              onChanged: (value) =>
                  setState(() => published = value),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: previewArticle,
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Preview Article'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 57,
            child: ElevatedButton(
              onPressed: saving ? null : () => save(),
              style: ElevatedButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
              ),
              child: Text(
                saving
                    ? 'Saving...'
                    : editing
                    ? 'Save Changes'
                    : 'Create Article',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
