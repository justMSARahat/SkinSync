
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class PhotoUploadScreen extends StatefulWidget {
  const PhotoUploadScreen({super.key});

  @override
  State<PhotoUploadScreen> createState() =>
      _PhotoUploadScreenState();
}

class _PhotoUploadScreenState
    extends State<PhotoUploadScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _isPicking = false;
  String? _error;
  String? _assessmentId;
  bool _readArguments = false;

  static const int _maxPhotoBytes = 10 * 1024 * 1024;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_readArguments) return;
    _readArguments = true;

    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map) {
      final rawId = args['assessmentId']?.toString();

      if (rawId != null && rawId.isNotEmpty) {
        _assessmentId = rawId;
      }
    }
  }

  String _detectMimeType(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }

    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }

    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) ==
            'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) ==
            'WEBP') {
      return 'image/webp';
    }

    throw const FormatException(
      'Please choose a JPEG, PNG or WebP image.',
    );
  }

  Future<void> _pickPhoto() async {
    if (_isPicking) return;

    setState(() {
      _isPicking = true;
      _error = null;
    });

    try {
      final XFile? selected = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );

      if (selected == null) return;

      final bytes = await selected.readAsBytes();

      if (bytes.isEmpty) {
        throw StateError('The selected image is empty.');
      }

      if (bytes.length > _maxPhotoBytes) {
        throw StateError(
          'Your photo is larger than 10 MB. '
              'Please choose a smaller photo.',
        );
      }

      final mimeType = _detectMimeType(bytes);

      if (!mounted) return;

      Navigator.of(context).pushNamed(
        '/screen/20',
        arguments: {
          'photoBytes': bytes,
          'mimeType': mimeType,
          if (_assessmentId != null)
            'assessmentId': _assessmentId,
        },
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString().replaceFirst(
          'Bad state: ',
          '',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  void _openCamera() {
    if (_isPicking) return;

    Navigator.of(context).pushNamed(
      '/screen/18',
      arguments: {
        if (_assessmentId != null)
          'assessmentId': _assessmentId,
      },
    );
  }

  Widget _feature({
    required IconData icon,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: AppColors.forest,
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body(13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadArea() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 40,
      ),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.sand,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.mist,
            ),
            child: const Icon(
              Icons.add_photo_alternate_outlined,
              size: 54,
              color: AppColors.forest,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Choose your photo',
            textAlign: TextAlign.center,
            style: AppTextStyles.display(26),
          ),

          const SizedBox(height: 12),

          Text(
            'Upload a clear photo of your face '
                'to begin your personalized skin assessment.',
            textAlign: TextAlign.center,
            style: AppTextStyles.muted(13),
          ),

          const SizedBox(height: 26),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isPicking ? null : _pickPhoto,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: AppColors.paper,
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(15),
                ),
              ),
              icon: const Icon(
                Icons.photo_library_outlined,
              ),
              label: Text(
                _isPicking
                    ? 'Opening gallery...'
                    : 'Choose from gallery',
              ),
            ),
          ),

          const SizedBox(height: 13),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isPicking ? null : _openCamera,
              icon: const Icon(
                Icons.camera_alt_outlined,
              ),
              label: const Text('Take a photo'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.forest,
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      bottomNavigationBar: null,

      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              AppRouter.go(context, 16, replace: true);
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          'Skin photo',
          style: AppTextStyles.body(14),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 550,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'SKINSYNC / AI SKIN STUDIO',
                    style: AppTextStyles.label(10),
                  ),

                  const SizedBox(height: 14),

                  Text(
                    'Your skin journey\nstarts here.',
                    style: AppTextStyles.display(35),
                  ),

                  const SizedBox(height: 25),

                  _buildUploadArea(),

                  const SizedBox(height: 26),

                  Text(
                    'For a better assessment',
                    style: AppTextStyles.display(22),
                  ),

                  const SizedBox(height: 18),

                  _feature(
                    icon: Icons.wb_sunny_outlined,
                    text:
                    'Choose an evenly lit environment.',
                  ),

                  _feature(
                    icon: Icons.face_outlined,
                    text:
                    'Keep your face visible and in focus.',
                  ),

                  _feature(
                    icon: Icons.auto_fix_off_outlined,
                    text:
                    'Avoid filters and beauty effects.',
                  ),

                  _feature(
                    icon: Icons.privacy_tip_outlined,
                    text:
                    'You will review the image and '
                        'consent before it is uploaded.',
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: AppTextStyles.body(12)
                          .copyWith(color: Colors.red),
                    ),
                  ],

                  const SizedBox(height: 22),

                  Text(
                    'Supported formats: JPEG, PNG, WebP. '
                        'Maximum size: 10 MB.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.muted(11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
