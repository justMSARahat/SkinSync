
import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import 'progress_ui.dart';
import '../../../../core/theme/app_colors.dart';

class ProgressPhotoCard extends StatelessWidget {
  const ProgressPhotoCard({
    super.key,
    required this.photo,
    this.onTap,
    this.height = 160,
  });

  final Map<String, dynamic> photo;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: ProgressService.instance.signedPhotoUrl(
        photo['storage_path'] as String,
      ),
      builder: (context, snapshot) {
        return InkWell(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: height,
                  child: snapshot.hasData
                      ? Image.network(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return const ColoredBox(
                        color: AppColors.mist,
                        child: Icon(
                          Icons.broken_image_outlined,
                        ),
                      );
                    },
                  )
                      : const ColoredBox(
                    color: AppColors.mist,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 6,
                  ),
                  child: Text(
                    ProgressUi.displayDate(
                      photo['photo_taken_at'] ??
                          photo['created_at'],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
