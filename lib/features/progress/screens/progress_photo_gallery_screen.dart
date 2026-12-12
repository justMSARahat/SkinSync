
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../widgets/progress_photo_card.dart';
import '../../../../core/theme/app_colors.dart';

class ProgressPhotoGalleryScreen extends StatefulWidget {
  const ProgressPhotoGalleryScreen({super.key});

  @override
  State<ProgressPhotoGalleryScreen> createState() =>
      _ProgressPhotoGalleryScreenState();
}

class _ProgressPhotoGalleryScreenState
    extends State<ProgressPhotoGalleryScreen> {
  late Future<List<Map<String, dynamic>>> photos;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    photos = ProgressService.instance.photos();
  }

  Future<void> remove(
      Map<String, dynamic> photo,
      ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete photo?'),
        content: const Text(
          'This permanently removes the selected progress photo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    try {
      await ProgressService.instance.deletePhoto(photo);

      if (mounted) {
        setState(reload);
      }
    } catch (error) {
      if (mounted) {
        ProgressUi.showError(context, error);
      }
    }
  }

  Future<void> preview(
      Map<String, dynamic> photo,
      ) async {
    try {
      final url =
      await ProgressService.instance.signedPhotoUrl(
        photo['storage_path'] as String,
      );

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) => Dialog(
          child: InteractiveViewer(
            child: Image.network(
              url,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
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
      'Progress Gallery',
      'Progress gallery',
      'Your personal skin reflections, stored privately.',
      [
        ProgressUi.action(
          'Add new photo',
              () => ProgressUi.go(context, 49),
          icon: Icons.add_a_photo_outlined,
        ),
        ProgressUi.gap(10),
        ProgressUi.action(
          'Compare before & after',
              () => ProgressUi.go(context, 51),
          outlined: true,
        ),
        ProgressUi.gap(18),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: photos,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ProgressUi.message(
                'Could not load photos: ${snapshot.error}',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.data!.isEmpty) {
              return ProgressUi.empty(
                'No photos yet',
                'Upload your first progress photo to start your gallery.',
                Icons.photo_library_outlined,
              );
            }

            final items = snapshot.data!;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: .77,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final photo = items[index];

                return Material(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    children: [
                      Expanded(
                        child: ProgressPhotoCard(
                          photo: photo,
                          height: 145,
                          onTap: () => preview(photo),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete photo',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.plum,
                        ),
                        onPressed: () => remove(photo),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
