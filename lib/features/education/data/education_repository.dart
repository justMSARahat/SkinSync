
import 'package:supabase_flutter/supabase_flutter.dart';

class EducationRepository {
  EducationRepository._();

  static final EducationRepository instance =
      EducationRepository._();

  final SupabaseClient client = Supabase.instance.client;

  String get userId {
    final id = client.auth.currentUser?.id;
    if (id == null) {
      throw StateError('Please sign in to continue.');
    }
    return id;
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final rows = await client
        .from('article_categories')
        .select('id, name')
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> getArticles({
    String? categoryId,
    String search = '',
    int? limit,
  }) async {
    var query = client
        .from('articles')
        .select(
          'id, category_id, title, summary, '
          'cover_image_path, created_at',
        )
        .eq('is_published', true);

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }

    final term = search.trim();
    if (term.isNotEmpty) {
      // Escape LIKE wildcard characters.
      final escaped = term
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');

      query = query.ilike('title', '%$escaped%');
    }

    final ordered = query.order(
      'created_at',
      ascending: false,
    );

    final rows = limit != null
        ? await ordered.limit(limit)
        : await ordered;

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>?> getArticle(
    String articleId,
  ) async {
    return client
        .from('articles')
        .select(
          'id, category_id, title, summary, '
          'body, cover_image_path, created_at',
        )
        .eq('id', articleId)
        .eq('is_published', true)
        .maybeSingle();
  }

  Future<Set<String>> getSavedArticleIds() async {
    final rows = await client
        .from('saved_articles')
        .select('article_id')
        .eq('user_id', userId);

    return rows
        .map((row) => row['article_id'] as String)
        .toSet();
  }

  Future<bool> isArticleSaved(String articleId) async {
    final row = await client
        .from('saved_articles')
        .select('article_id')
        .eq('user_id', userId)
        .eq('article_id', articleId)
        .maybeSingle();

    return row != null;
  }

  Future<void> saveArticle(String articleId) async {
    await client.from('saved_articles').upsert(
      {
        'user_id': userId,
        'article_id': articleId,
      },
      onConflict: 'user_id,article_id',
    );
  }

  Future<void> removeSavedArticle(
    String articleId,
  ) async {
    await client
        .from('saved_articles')
        .delete()
        .eq('user_id', userId)
        .eq('article_id', articleId);
  }

  Future<List<Map<String, dynamic>>>
      getSavedArticles() async {
    final savedRows = await client
        .from('saved_articles')
        .select('article_id')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    if (savedRows.isEmpty) return [];

    final ids = savedRows
        .map((row) => row['article_id'] as String)
        .toList();

    final articleRows = await client
        .from('articles')
        .select(
          'id, title, summary, '
          'category_id, created_at',
        )
        .eq('is_published', true)
        .inFilter('id', ids);

    final byId = {
      for (final row in articleRows)
        row['id'] as String:
            Map<String, dynamic>.from(row),
    };

    return ids
        .where(byId.containsKey)
        .map((id) => byId[id]!)
        .toList();
  }
}
