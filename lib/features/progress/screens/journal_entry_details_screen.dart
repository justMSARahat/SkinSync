
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/botanical_widgets.dart';

class JournalEntryDetailsScreen extends StatefulWidget {
  const JournalEntryDetailsScreen({super.key});

  @override
  State<JournalEntryDetailsScreen> createState() =>
      _JournalEntryDetailsScreenState();
}

class _JournalEntryDetailsScreenState
    extends State<JournalEntryDetailsScreen> {
  Map<String, dynamic>? entry;
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (initialized) return;
    initialized = true;

    final args =
        ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      entry = args;
    }
  }

  Future<void> edit() async {
    if (entry == null) return;

    final result = await Navigator.pushNamed(
      context,
      '/screen/54',
      arguments: entry,
    );

    if (result != true || !mounted) return;

    try {
      final rows =
      await ProgressService.instance.journals();

      final match = rows.where(
            (row) => row['id'] == entry!['id'],
      );

      if (match.isNotEmpty) {
        setState(() => entry = match.first);
      }
    } catch (error) {
      if (mounted) {
        ProgressUi.showError(context, error);
      }
    }
  }

  Future<void> delete() async {
    if (entry == null) return;

    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Delete this reflection?',
        ),
        content: const Text(
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    try {
      await ProgressService.instance.deleteJournal(
        entry!['id'] as String,
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        ProgressUi.showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProgressUi.page(
      context,
      'Journal Entry',
      'Your reflection',
      'A moment from your skincare journey.',
      [
        if (entry == null)
          ProgressUi.empty(
            'No entry selected',
            'Open a reflection from your journal to view it.',
            Icons.menu_book_outlined,
          )
        else ...[
          SkinCard(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  ProgressUi.displayDate(
                    entry!['entry_date'],
                  ),
                  style: AppTextStyles.label(12),
                ),
                ProgressUi.gap(12),
                Text(
                  (entry!['title'] ?? '')
                      .toString()
                      .trim()
                      .isEmpty
                      ? 'Daily reflection'
                      : entry!['title'].toString(),
                  style: AppTextStyles.title(25),
                ),
                ProgressUi.gap(8),
                Chip(
                  label: Text(
                    (entry!['mood'] ??
                        'Not specified')
                        .toString(),
                  ),
                  backgroundColor: AppColors.mist,
                ),
                ProgressUi.gap(12),
                SelectableText(
                  (entry!['body'] ?? '').toString(),
                  style: AppTextStyles.body(15),
                ),
              ],
            ),
          ),
          ProgressUi.gap(16),
          ProgressUi.action(
            'Edit reflection',
            edit,
            icon: Icons.edit_outlined,
          ),
          ProgressUi.gap(10),
          ProgressUi.action(
            'Delete reflection',
            delete,
            outlined: true,
            icon: Icons.delete_outline,
          ),
        ],
        ProgressUi.gap(12),
        ProgressUi.action(
          'Back to journal',
              () => Navigator.pop(context),
          outlined: true,
        ),
      ],
    );
  }
}
