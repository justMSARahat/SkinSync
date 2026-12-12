
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/botanical_widgets.dart';

import '../widgets/education_ui.dart';
import 'article_list_screen.dart';

class ArticleDetailsScreen extends StatefulWidget {
  const ArticleDetailsScreen({
    super.key,
    this.articleId,
  });

  final String? articleId;

  @override
  State<ArticleDetailsScreen> createState() =>
      _ArticleDetailsScreenState();
}

class _ArticleDetailsScreenState
    extends State<ArticleDetailsScreen> {
  final SupabaseClient supabase =
      Supabase.instance.client;

  Map<String, dynamic>? article;

  bool isLoading = true;
  bool isSaved = false;
  bool isSaving = false;
  bool bookmarkAvailable = true;

  String? errorMessage;
  int requestId = 0;

  @override
  void initState() {
    super.initState();
    loadArticle();
  }

  @override
  void didUpdateWidget(
      covariant ArticleDetailsScreen oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.articleId != widget.articleId) {
      loadArticle();
    }
  }

  @override
  void dispose() {
    requestId++;
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> loadArticle() async {
    final currentRequest = ++requestId;
    final id = widget.articleId;

    setState(() {
      isLoading = true;
      errorMessage = null;
      article = null;
      isSaved = false;
      bookmarkAvailable = true;
    });

    if (id == null || id.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      // First, fetch only the article.
      // This query does NOT depend on saved_articles.
      final result = await supabase
          .from('articles')
          .select('*')
          .eq('id', id)
          .eq('is_published', true)
          .maybeSingle();

      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      if (result == null) {
        setState(() {
          isLoading = false;
          errorMessage =
          'Article not found. It may be unpublished '
              'or inaccessible to this account.';
        });
        return;
      }

      // Immediately show the loaded article.
      setState(() {
        article = Map<String, dynamic>.from(result);
        isLoading = false;
      });

      // Only after article loading succeeds,
      // check the current user's bookmark.
      await loadBookmark(
        id,
        currentRequest,
      );
    } on PostgrestException catch (error) {
      debugPrint(
        'ARTICLE DATABASE ERROR: ${error.message}',
      );

      debugPrint(
        'ARTICLE ERROR CODE: ${error.code}',
      );

      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage =
        'Supabase ${error.code}: ${error.message}';
      });
    } catch (error, stackTrace) {
      debugPrint('ARTICLE LOADING ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage =
        'Article request failed: $error';
      });
    }
  }

  Future<void> loadBookmark(
      String articleId,
      int currentRequest,
      ) async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        bookmarkAvailable = false;
      });
      return;
    }

    try {
      final bookmark = await supabase
          .from('saved_articles')
          .select('article_id')
          .eq('user_id', user.id)
          .eq('article_id', articleId)
          .maybeSingle();

      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        isSaved = bookmark != null;
        bookmarkAvailable = true;
      });
    } catch (error) {
      debugPrint('BOOKMARK ERROR: $error');

      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        bookmarkAvailable = false;
      });
    }
  }

  Future<void> toggleBookmark() async {
    final user = supabase.auth.currentUser;
    final id = widget.articleId;

    if (user == null) {
      showMessage('Please log in first.');
      return;
    }

    if (id == null ||
        article == null ||
        isSaving ||
        !bookmarkAvailable) {
      return;
    }

    final newSavedState = !isSaved;

    setState(() {
      isSaving = true;
    });

    try {
      if (newSavedState) {
        await supabase
            .from('saved_articles')
            .upsert(
          {
            'user_id': user.id,
            'article_id': id,
          },
          onConflict: 'user_id,article_id',
        );
      } else {
        await supabase
            .from('saved_articles')
            .delete()
            .eq('user_id', user.id)
            .eq('article_id', id);
      }

      if (!mounted || widget.articleId != id) {
        return;
      }

      setState(() {
        isSaved = newSavedState;
      });

      showMessage(
        newSavedState
            ? 'Article saved successfully.'
            : 'Article removed from saved.',
      );
    } on PostgrestException catch (error) {
      debugPrint(
        'SAVE ARTICLE ERROR: ${error.message}',
      );

      showMessage(
        'Bookmark error: ${error.message}',
      );
    } catch (error) {
      debugPrint('SAVE ARTICLE ERROR: $error');

      showMessage(
        'Unable to update your saved articles.',
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Future<void> openArticleList() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) =>
        const ArticleListScreen(),
      ),
    );
  }

  Widget buildEmptyState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const EducationHeader(
          title: 'Discover\nsomething new.',
          subtitle:
          'Explore the SkinSync skincare library.',
        ),

        const EducationMessage(
          message:
          'Choose an article from the article list.',
        ),

        const SizedBox(height: 20),

        SkinButton(
          'Browse articles',
          onTap: openArticleList,
        ),
      ],
    );
  }

  Widget buildErrorState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkinNotice(
          errorMessage ??
              'Could not load this article.',
        ),

        const SizedBox(height: 18),

        SkinButton(
          'Try again',
          onTap: loadArticle,
        ),

        const SizedBox(height: 14),

        SkinButton(
          'Browse articles',
          outlined: true,
          onTap: openArticleList,
        ),
      ],
    );
  }

  Widget buildArticleContent() {
    final data = article!;

    final title =
        data['title']?.toString() ?? '';

    final summary =
        data['summary']?.toString() ?? '';

    final body =
        data['body']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EducationHeader(
          title: title,
          subtitle: summary,
        ),

        SkinCard(
          color: AppColors.mist,
          child: Row(
            children: [
              const Icon(
                Icons.auto_stories_outlined,
                size: 38,
                color: AppColors.forest,
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Text(
                  'SKINSYNC EDUCATION',
                  style: AppTextStyles.label(11),
                ),
              ),

              Icon(
                isSaved
                    ? Icons.bookmark
                    : Icons.bookmark_outline,
                size: 25,
                color: AppColors.forest,
              ),
            ],
          ),
        ),

        const SizedBox(height: 25),

        Text(
          body.isEmpty
              ? 'Article content is not available.'
              : body,
          style: AppTextStyles.body(15).copyWith(
            height: 1.65,
          ),
        ),

        const SizedBox(height: 28),

        if (!bookmarkAvailable) ...[
          const SkinNotice(
            'Bookmarking is temporarily unavailable. '
                'You can still read the article.',
          ),

          const SizedBox(height: 15),

          SkinButton(
            'Retry bookmark connection',
            outlined: true,
            onTap: loadArticle,
          ),
        ] else
          SkinButton(
            isSaved
                ? 'Remove from saved'
                : 'Save this article',
            onTap: isSaving
                ? null
                : toggleBookmark,
          ),

        const SizedBox(height: 18),

        const SkinNotice(
          'This content is for general skincare '
              'education only and does not replace '
              'professional medical advice.',
        ),

        const SizedBox(height: 24),

        SkinButton(
          'Back to articles',
          outlined: true,
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              openArticleList();
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return EducationScaffold(
      pageTitle: 'Article Details',
      onRefresh: loadArticle,
      children: [
        if (isLoading)
          const EducationLoading()
        else if (errorMessage != null)
          buildErrorState()
        else if (article == null)
            buildEmptyState()
          else
            buildArticleContent(),
      ],
    );
  }
}
