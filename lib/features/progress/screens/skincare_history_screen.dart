
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../../../../core/widgets/botanical_widgets.dart';

class SkincareHistoryScreen extends StatefulWidget {
  const SkincareHistoryScreen({super.key});

  @override
  State<SkincareHistoryScreen> createState() =>
      _SkincareHistoryScreenState();
}

class _SkincareHistoryScreenState
    extends State<SkincareHistoryScreen> {
  late Future<List<int>> counts;

  @override
  void initState() {
    super.initState();

    counts = Future.wait([
      ProgressService.instance.photos().then(
            (photos) => photos.length,
      ),
      ProgressService.instance.journals().then(
            (entries) => entries.length,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ProgressUi.page(
      context,
      'Skincare History',
      'Skincare history',
      'Reflect on your changing routine.',
      [
        FutureBuilder<List<int>>(
          future: counts,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProgressUi.message(
                'Could not load history counts: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return Row(
              children: [
                SkinStat(
                  'Photos',
                  '${snapshot.data![0]}',
                ),
                const SizedBox(width: 10),
                SkinStat(
                  'Journal notes',
                  '${snapshot.data![1]}',
                ),
              ],
            );
          },
        ),
        ProgressUi.gap(20),
        ProgressUi.tile(
          'Routine records',
          'Explore your routine calendar',
          Icons.today_outlined,
              () => ProgressUi.go(context, 32),
        ),
        ProgressUi.tile(
          'Photo timeline',
          'See your actual progress photos',
          Icons.photo_library_outlined,
              () => ProgressUi.go(context, 52),
        ),
        ProgressUi.tile(
          'Journal entries',
          'Read and edit your observations',
          Icons.menu_book_outlined,
              () => ProgressUi.go(context, 53),
        ),
        ProgressUi.tile(
          'Before & after',
          'Compare saved images',
          Icons.compare_outlined,
              () => ProgressUi.go(context, 51),
        ),
      ],
    );
  }
}
