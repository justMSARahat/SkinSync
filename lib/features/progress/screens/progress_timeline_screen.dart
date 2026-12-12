
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../../../../core/theme/app_colors.dart';

class ProgressTimelineScreen extends StatelessWidget {
  const ProgressTimelineScreen({super.key});

  Future<List<Map<String, dynamic>>> timeline() async {
    final service = ProgressService.instance;

    final results = await Future.wait([
      service.photos(),
      service.journals(),
    ]);

    final events = <Map<String, dynamic>>[];

    for (final photo in results[0]) {
      events.add({
        'type': 'photo',
        'date':
        photo['photo_taken_at'] ?? photo['created_at'],
        'data': photo,
      });
    }

    for (final journal in results[1]) {
      events.add({
        'type': 'journal',
        'date': journal['entry_date'],
        'data': journal,
      });
    }

    events.sort(
          (a, b) {
        final dateA = DateTime.tryParse(
          a['date']?.toString() ?? '',
        ) ??
            DateTime(2000);

        final dateB = DateTime.tryParse(
          b['date']?.toString() ?? '',
        ) ??
            DateTime(2000);

        return dateB.compareTo(dateA);
      },
    );

    return events;
  }

  @override
  Widget build(BuildContext context) {
    return ProgressUi.page(
      context,
      'Progress Timeline',
      'Progress timeline',
      'Look back on the little victories.',
      [
        FutureBuilder<List<Map<String, dynamic>>>(
          future: timeline(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProgressUi.message(
                'Could not load your timeline: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.data!.isEmpty) {
              return ProgressUi.empty(
                'Your timeline starts today',
                'Save a photo or write a journal entry '
                    'to create your first milestone.',
                Icons.timeline_outlined,
              );
            }

            return Column(
              children: snapshot.data!.map((event) {
                final isPhoto = event['type'] == 'photo';

                final row =
                event['data'] as Map<String, dynamic>;

                final title = isPhoto
                    ? 'Progress photo'
                    : (row['title']?.toString().isNotEmpty ==
                    true
                    ? row['title'].toString()
                    : 'Journal reflection');

                final description = isPhoto
                    ? 'A new progress photo was saved.'
                    : (row['body'] ?? '').toString();

                return Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: AppColors.mist,
                          child: Icon(
                            isPhoto
                                ? Icons.photo_camera_outlined
                                : Icons.menu_book_outlined,
                            color: AppColors.forest,
                            size: 17,
                          ),
                        ),
                        Container(
                          height: 52,
                          width: 2,
                          color: AppColors.sage,
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ProgressUi.tile(
                        title,
                        '${ProgressUi.displayDate(event['date'])}\n'
                            '$description',
                        isPhoto
                            ? Icons.collections_outlined
                            : Icons.edit_note_outlined,
                            () {
                          if (isPhoto) {
                            ProgressUi.go(context, 50);
                          } else {
                            Navigator.pushNamed(
                              context,
                              '/screen/55',
                              arguments: row,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                );
              }).toList(),
            );
          },
        ),
        ProgressUi.gap(14),
        ProgressUi.action(
          'Add your observation',
              () => ProgressUi.go(context, 54),
        ),
      ],
    );
  }
}
