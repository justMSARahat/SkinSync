
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';

class SkincareJournalScreen extends StatefulWidget {
  const SkincareJournalScreen({super.key});

  @override
  State<SkincareJournalScreen> createState() =>
      _SkincareJournalScreenState();
}

class _SkincareJournalScreenState
    extends State<SkincareJournalScreen> {
  late Future<List<Map<String, dynamic>>> entries;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    entries = ProgressService.instance.journals();
  }

  Future<void> openEntry(
      Map<String, dynamic> entry,
      ) async {
    await Navigator.pushNamed(
      context,
      '/screen/55',
      arguments: entry,
    );

    if (mounted) setState(load);
  }

  @override
  Widget build(BuildContext context) {
    return ProgressUi.page(
      context,
      'Skincare Journal',
      'Your skincare journal',
      'Remember how your skin feels, day by day.',
      [
        ProgressUi.action(
          'New journal entry',
              () async {
            await Navigator.pushNamed(
              context,
              '/screen/54',
            );

            if (mounted) setState(load);
          },
          icon: Icons.edit_note_outlined,
        ),
        ProgressUi.gap(18),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: entries,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProgressUi.message(
                'Could not load your journal: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.data!.isEmpty) {
              return ProgressUi.empty(
                'No reflections yet',
                'Write a few words about how your skin feels today.',
                Icons.menu_book_outlined,
              );
            }

            return Column(
              children: snapshot.data!.map((entry) {
                final title =
                (entry['title'] as String?)
                    ?.trim()
                    .isNotEmpty ==
                    true
                    ? entry['title'].toString()
                    : 'Daily reflection';

                final subtitle =
                    '${ProgressUi.displayDate(entry['entry_date'])} '
                    '· ${entry['mood'] ?? 'No mood'}\n'
                    '${entry['body'] ?? ''}';

                return ProgressUi.tile(
                  title,
                  subtitle,
                  Icons.menu_book_outlined,
                      () => openEntry(entry),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
