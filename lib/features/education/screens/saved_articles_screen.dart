
import 'package:flutter/material.dart';

import '../data/education_repository.dart';
import '../widgets/education_ui.dart';
import 'article_details_screen.dart';
import 'article_list_screen.dart';

class SavedArticlesScreen extends StatefulWidget {
  const SavedArticlesScreen({super.key});

  @override
  State<SavedArticlesScreen> createState() =>
      _SavedArticlesScreenState();
}

class _SavedArticlesScreenState
    extends State<SavedArticlesScreen> {
  final repository = EducationRepository.instance;

  List<Map<String, dynamic>> savedArticles = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadSavedArticles();
  }

  Future<void> loadSavedArticles() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await repository.getSavedArticles();

      if (!mounted) return;

      setState(() {
        savedArticles = data;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('Saved articles: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
        'Could not load your saved articles.';
      });
    }
  }

  Future<void> openArticle(String id) async {
    await pushEducationPage(
      context,
      ArticleDetailsScreen(articleId: id),
    );

    if (mounted) {
      await loadSavedArticles();
    }
  }

  @override
  Widget build(BuildContext context) {
    return EducationScaffold(
      pageTitle: 'Saved Articles',
      onRefresh: loadSavedArticles,
      children: [
        const EducationHeader(
          title: 'Your saved\nreading.',
          subtitle:
          'Keep the skincare knowledge you love.',
        ),

        if (isLoading)
          const EducationLoading()
        else if (errorMessage != null)
          EducationMessage(
            message: errorMessage!,
            onRetry: loadSavedArticles,
          )
        else if (savedArticles.isEmpty) ...[
            const EducationMessage(
              message:
              'You have not saved any articles yet.',
            ),

            const SizedBox(height: 20),

            // Use the shared original-style button.
            Builder(
              builder: (context) {
                return TextButton.icon(
                  onPressed: () => pushEducationPage(
                    context,
                    const ArticleListScreen(),
                  ),
                  icon: const Icon(
                    Icons.menu_book_outlined,
                  ),
                  label: const Text('Browse articles'),
                );
              },
            ),
          ] else
            ...savedArticles.map(
                  (article) => EducationArticleTile(
                title: article['title'] as String,
                subtitle:
                article['summary'] as String? ?? '',
                icon: Icons.bookmark_outlined,
                onTap: () => openArticle(
                  article['id'] as String,
                ),
              ),
            ),
      ],
    );
  }
}
