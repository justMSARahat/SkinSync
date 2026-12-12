
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/botanical_widgets.dart';

class CreateJournalEntryScreen extends StatefulWidget {
  const CreateJournalEntryScreen({super.key});

  @override
  State<CreateJournalEntryScreen> createState() =>
      _CreateJournalEntryScreenState();
}

class _CreateJournalEntryScreenState
    extends State<CreateJournalEntryScreen> {
  final title = TextEditingController();
  final body = TextEditingController();

  DateTime date = DateTime.now();
  String mood = 'Comfortable';

  bool saving = false;
  bool initialized = false;

  String? id;

  static const moods = [
    'Comfortable',
    'Dry',
    'Oily',
    'Sensitive',
    'Breakout concern',
    'Not sure',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (initialized) return;
    initialized = true;

    final args =
        ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      id = args['id'] as String?;

      title.text =
          (args['title'] ?? '').toString();

      body.text =
          (args['body'] ?? '').toString();

      if (moods.contains(args['mood'])) {
        mood = args['mood'] as String;
      }

      date = DateTime.tryParse(
        (args['entry_date'] ?? '').toString(),
      ) ??
          DateTime.now();
    }
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (body.text.trim().isEmpty) {
      ProgressUi.showError(
        context,
        StateError('Write a reflection first.'),
      );
      return;
    }

    setState(() => saving = true);

    try {
      await ProgressService.instance.saveJournal(
        id: id,
        title: title.text,
        body: body.text,
        mood: mood,
        date: date,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Journal entry saved.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ProgressUi.showError(context, error);
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProgressUi.page(
      context,
      'Journal Entry',
      id == null
          ? 'Write your reflection'
          : 'Edit reflection',
      'How does your skin feel today?',
      [
        SkinField(
          'Entry title',
          controller: title,
          hint: 'Today’s skincare reflection',
        ),
        ProgressUi.gap(16),
        SkinField(
          'Your journal entry',
          controller: body,
          hint: 'Today my skin feels...',
          lines: 6,
        ),
        ProgressUi.gap(16),
        Text(
          'How does your skin feel?',
          style: AppTextStyles.label(12),
        ),
        ProgressUi.gap(8),
        Wrap(
          spacing: 8,
          runSpacing: 7,
          children: moods.map((value) {
            return SkinTag(
              value,
              selected: mood == value,
              onTap: () {
                setState(() => mood = value);
              },
            );
          }).toList(),
        ),
        ProgressUi.gap(16),
        SkinCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.forest,
            ),
            title: const Text('Entry date'),
            subtitle: Text(
              ProgressUi.displayDate(
                date.toIso8601String(),
              ),
            ),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(2010),
                lastDate: DateTime.now(),
              );

              if (picked != null) {
                setState(() => date = picked);
              }
            },
          ),
        ),
        ProgressUi.gap(16),
        ProgressUi.action(
          saving
              ? 'Saving...'
              : id == null
              ? 'Save reflection'
              : 'Save changes',
          saving ? null : save,
        ),
        ProgressUi.gap(10),
        ProgressUi.message(
          'Your journal is private. Record observations '
              'without worrying about being perfect.',
        ),
      ],
    );
  }
}
