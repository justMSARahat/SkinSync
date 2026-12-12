
import 'package:flutter/material.dart';

import '../data/education_repository.dart';
import '../widgets/education_ui.dart';
import 'article_list_screen.dart';

class ArticleCategoriesScreen extends StatefulWidget {
  const ArticleCategoriesScreen({super.key});

  @override
  State<ArticleCategoriesScreen> createState() =>
      _ArticleCategoriesScreenState();
}

class _ArticleCategoriesScreenState
    extends State<ArticleCategoriesScreen> {
  final repository = EducationRepository.instance;

  List<Map<String, dynamic>> categories = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await repository.getCategories();

      if (!mounted) return;

      setState(() {
        categories = data;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('Article categories: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
        'Could not load article categories.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return EducationScaffold(
      pageTitle: 'Article Categories',
      onRefresh: loadCategories,
      children: [
        const EducationHeader(
          title: 'Explore by\ntopic.',
          subtitle:
          'Find skincare knowledge that interests you.',
        ),

        EducationArticleTile(
          title: 'All articles',
          subtitle: 'Explore the complete library',
          icon: Icons.auto_stories_outlined,
          onTap: () => pushEducationPage(
            context,
            const ArticleListScreen(),
          ),
        ),

        const SizedBox(height: 16),

        if (isLoading)
          const EducationLoading()
        else if (errorMessage != null)
          EducationMessage(
            message: errorMessage!,
            onRetry: loadCategories,
          )
        else if (categories.isEmpty)
            const EducationMessage(
              message:
              'No education categories are available yet.',
            )
          else
            ...categories.map(
                  (category) => EducationArticleTile(
                title: category['name'] as String,
                subtitle: 'Explore this topic',
                icon: Icons.spa_outlined,
                onTap: () => pushEducationPage(
                  context,
                  ArticleListScreen(
                    categoryId: category['id'] as String,
                    categoryName:
                    category['name'] as String,
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
