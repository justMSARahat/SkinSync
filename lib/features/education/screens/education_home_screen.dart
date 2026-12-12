
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

import '../data/education_repository.dart';
import '../widgets/education_ui.dart';

import 'article_categories_screen.dart';
import 'article_list_screen.dart';
import 'article_details_screen.dart';
import 'saved_articles_screen.dart';

class EducationHomeScreen extends StatefulWidget {
  const EducationHomeScreen({super.key});

  @override
  State<EducationHomeScreen> createState() =>
      _EducationHomeScreenState();
}

class SkincareEducationHomeScreen
    extends EducationHomeScreen {
  const SkincareEducationHomeScreen({super.key});
}

class _EducationHomeScreenState
    extends State<EducationHomeScreen> {
  final repository = EducationRepository.instance;

  List<Map<String, dynamic>> latestArticles = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadArticles();
  }

  Future<void> loadArticles() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await repository.getArticles(limit: 3);

      if (!mounted) return;

      setState(() {
        latestArticles = data;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('Education Home: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
        'Could not load skincare articles.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return EducationScaffold(
      pageTitle: 'Skincare Education',
      onRefresh: loadArticles,
      children: [
        const EducationHeader(
          title: 'Learn to care\nfor your skin.',
          subtitle:
          'Gentle knowledge for everyday skincare.',
        ),

        SkinCard(
          color: AppColors.mist,
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.auto_stories_outlined,
                color: AppColors.forest,
                size: 42,
              ),
              const SizedBox(height: 16),
              Text(
                'THE SKINCARE LIBRARY',
                style: AppTextStyles.label(10),
              ),
              const SizedBox(height: 10),
              Text(
                'Knowledge is care.',
                style: AppTextStyles.display(28),
              ),
              const SizedBox(height: 8),
              Text(
                'Explore helpful articles, '
                    'ingredients, and everyday skincare.',
                style: AppTextStyles.muted(13),
              ),
            ],
          ),
        ),

        const SizedBox(height: 23),

        Text(
          'EXPLORE THE LIBRARY',
          style: AppTextStyles.label(12),
        ),

        const SizedBox(height: 12),

        EducationArticleTile(
          title: 'Article categories',
          subtitle: 'Discover skincare topics',
          icon: Icons.category_outlined,
          onTap: () => pushEducationPage(
            context,
            const ArticleCategoriesScreen(),
          ),
        ),

        EducationArticleTile(
          title: 'All articles',
          subtitle: 'Read published skincare guides',
          icon: Icons.menu_book_outlined,
          onTap: () => pushEducationPage(
            context,
            const ArticleListScreen(),
          ),
        ),

        EducationArticleTile(
          title: 'Saved articles',
          subtitle: 'Your personal reading collection',
          icon: Icons.bookmark_outline,
          onTap: () => pushEducationPage(
            context,
            const SavedArticlesScreen(),
          ),
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: Text(
                'LATEST ARTICLES',
                style: AppTextStyles.label(12),
              ),
            ),
            TextButton(
              onPressed: () => pushEducationPage(
                context,
                const ArticleListScreen(),
              ),
              child: const Text('View all'),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (isLoading)
          const EducationLoading()
        else if (errorMessage != null)
          EducationMessage(
            message: errorMessage!,
            onRetry: loadArticles,
          )
        else if (latestArticles.isEmpty)
            const EducationMessage(
              message:
              'No published articles are available yet.',
            )
          else
            ...latestArticles.map(
                  (article) => EducationArticleTile(
                title: article['title'] as String,
                subtitle:
                article['summary'] as String? ?? '',
                onTap: () => pushEducationPage(
                  context,
                  ArticleDetailsScreen(
                    articleId: article['id'] as String,
                  ),
                ),
              ),
            ),

        const SizedBox(height: 18),

        const SkinNotice(
          'Skincare education is general guidance, '
              'not a medical diagnosis.',
        ),
      ],
    );
  }
}
