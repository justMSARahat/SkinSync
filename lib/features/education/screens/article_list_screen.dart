
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

import '../data/education_repository.dart';
import '../widgets/education_ui.dart';
import 'article_details_screen.dart';

class ArticleListScreen extends StatefulWidget {
  const ArticleListScreen({
    super.key,
    this.categoryId,
    this.categoryName,
  });

  final String? categoryId;
  final String? categoryName;

  @override
  State<ArticleListScreen> createState() =>
      _ArticleListScreenState();
}

class _ArticleListScreenState
    extends State<ArticleListScreen> {
  final EducationRepository repository =
      EducationRepository.instance;

  final TextEditingController searchController =
  TextEditingController();

  List<Map<String, dynamic>> articles = [];

  bool isLoading = true;
  String? errorMessage;

  int requestId = 0;

  @override
  void initState() {
    super.initState();
    loadArticles();
  }

  @override
  void didUpdateWidget(
      covariant ArticleListScreen oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.categoryId != widget.categoryId) {
      loadArticles();
    }
  }

  @override
  void dispose() {
    requestId++;
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadArticles() async {
    final currentRequest = ++requestId;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await repository.getArticles(
        categoryId: widget.categoryId,
        search: searchController.text.trim(),
      );

      if (!mounted || currentRequest != requestId) {
        return;
      }

      setState(() {
        articles = data;
        isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Article list error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted || currentRequest != requestId) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = 'Could not load articles.';
      });
    }
  }

  void clearSearch() {
    searchController.clear();
    loadArticles();
  }

  Future<void> openArticle(String articleId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ArticleDetailsScreen(
          articleId: articleId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EducationScaffold(
      pageTitle: widget.categoryName ?? 'All Articles',
      onRefresh: loadArticles,
      children: [
        EducationHeader(
          title: widget.categoryName ??
              'The skincare\nreading room.',
          subtitle: widget.categoryId == null
              ? 'Explore articles about healthy skincare.'
              : 'Explore articles from this category.',
        ),

        // Search field
        TextField(
          controller: searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => loadArticles(),
          decoration: InputDecoration(
            hintText: 'Search articles',
            prefixIcon: const Icon(
              Icons.search,
              color: AppColors.forest,
            ),
            suffixIcon: IconButton(
              tooltip: 'Clear search',
              onPressed: clearSearch,
              icon: const Icon(
                Icons.close,
                color: AppColors.forest,
              ),
            ),
            filled: true,
            fillColor: AppColors.paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Article section heading
        Row(
          children: [
            Expanded(
              child: Text(
                'PUBLISHED ARTICLES',
                style: AppTextStyles.label(11),
              ),
            ),

            TextButton.icon(
              onPressed: isLoading ? null : loadArticles,
              icon: const Icon(
                Icons.search,
                size: 18,
                color: AppColors.forest,
              ),
              label: const Text('Search'),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Loading
        if (isLoading)
          const EducationLoading()

        // Database error
        else if (errorMessage != null)
          EducationMessage(
            message: errorMessage!,
            onRetry: loadArticles,
          )

        // No articles
        else if (articles.isEmpty)
            EducationMessage(
              message: searchController.text.trim().isEmpty
                  ? 'No published articles available yet.'
                  : 'No articles match your search.',
            )

          // Real Supabase articles
          else
            ...articles.map((article) {
              final id = article['id'] as String;
              final title =
                  article['title'] as String? ?? '';
              final summary =
                  article['summary'] as String? ?? '';

              return EducationArticleTile(
                title: title,
                subtitle: summary,
                icon: Icons.menu_book_outlined,
                onTap: () => openArticle(id),
              );
            }),

        const SizedBox(height: 24),
      ],
    );
  }
}
