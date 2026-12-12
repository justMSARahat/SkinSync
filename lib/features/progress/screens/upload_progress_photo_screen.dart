
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/progress_service.dart';
import '../widgets/progress_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/botanical_widgets.dart';

class UploadProgressPhotoScreen extends StatefulWidget {
  const UploadProgressPhotoScreen({super.key});

  @override
  State<UploadProgressPhotoScreen> createState() =>
      _UploadProgressPhotoScreenState();
}

class _UploadProgressPhotoScreenState
    extends State<UploadProgressPhotoScreen> {
  Uint8List? image;

  DateTime capturedAt = DateTime.now();
  bool saving = false;

  Future<void> pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 950,
        maxHeight: 950,
        imageQuality: 55,
        preferredCameraDevice: CameraDevice.front,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.lengthInBytes > 1048576) {
        throw StateError(
          'Photo still exceeds 1 MB. Select a smaller picture.',
        );
      }

      if (mounted) {
        setState(() {
          image = bytes;
          capturedAt = DateTime.now();
        });
      }
    } catch (error) {
      if (mounted) {
        ProgressUi.showError(context, error);
      }
    }
  }

  Future<void> save() async {
    if (image == null) return;

    setState(() => saving = true);

    try {
      await ProgressService.instance.uploadProgressPhoto(
        image!,
        capturedAt,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo saved privately.'),
        ),
      );

      Navigator.pushReplacementNamed(
        context,
        '/screen/50',
      );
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
      'Upload Progress Photo',
      'Capture your progress',
      'Consistent lighting and angles make comparisons more meaningful.',
      [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: image == null
              ? Container(
            height: 270,
            color: AppColors.mist,
            child: const Icon(
              Icons.add_a_photo_outlined,
              size: 54,
              color: AppColors.sage,
            ),
          )
              : Image.memory(
            image!,
            height: 270,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        ProgressUi.gap(18),
        ProgressUi.action(
          'Take photo',
          saving ? null : () => pick(ImageSource.camera),
          icon: Icons.camera_alt_outlined,
        ),
        ProgressUi.gap(10),
        ProgressUi.action(
          'Choose from gallery',
          saving ? null : () => pick(ImageSource.gallery),
          outlined: true,
          icon: Icons.photo_library_outlined,
        ),
        ProgressUi.gap(14),
        SkinCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Photo date'),
            subtitle: Text(
              ProgressUi.displayDate(
                capturedAt.toIso8601String(),
              ),
            ),
            trailing: const Icon(
              Icons.calendar_month_outlined,
            ),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: capturedAt,
                firstDate: DateTime(2010),
                lastDate: DateTime.now(),
              );

              if (picked != null) {
                setState(() => capturedAt = picked);
              }
            },
          ),
        ),
        ProgressUi.gap(14),
        ProgressUi.action(
          saving ? 'Uploading...' : 'Save progress photo',
          image == null || saving ? null : save,
        ),
        ProgressUi.gap(12),
        ProgressUi.message(
          'Your progress photos are stored privately for your account. '
              'Avoid filters; use a similar angle and lighting each time.',
        ),
      ],
    );
  }
}
