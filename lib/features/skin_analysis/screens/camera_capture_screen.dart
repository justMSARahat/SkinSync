
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() =>
      _CameraCaptureScreenState();
}

class _CameraCaptureScreenState
    extends State<CameraCaptureScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _isCapturing = false;
  bool _initialized = false;

  String? _assessmentId;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final arguments =
        ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final id = arguments['assessmentId']?.toString();

      if (id != null && id.isNotEmpty) {
        _assessmentId = id;
      }
    }
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing) return;

    setState(() {
      _isCapturing = true;
      _error = null;
    });

    try {
      // Opens the system's native camera app.
      // Does not bind Flutter CameraX preview streams.
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );

      if (photo == null) return;

      final Uint8List bytes = await photo.readAsBytes();

      if (bytes.isEmpty) {
        throw StateError('The captured photo is empty.');
      }

      if (bytes.length > 10 * 1024 * 1024) {
        throw StateError(
          'Photo is too large. Maximum size is 10 MB.',
        );
      }

      if (!mounted) return;

      Navigator.of(context).pushNamed(
        '/screen/20',
        arguments: {
          'photoBytes': bytes,
          'mimeType': 'image/jpeg',
          if (_assessmentId != null)
            'assessmentId': _assessmentId,
        },
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  void _openGallery() {
    if (_isCapturing) return;

    Navigator.of(context).pushNamed(
      '/screen/19',
      arguments: {
        if (_assessmentId != null)
          'assessmentId': _assessmentId,
      },
    );
  }

  Widget _buildFeature(
      IconData icon,
      String description,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
            color: AppColors.forest,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              description,
              style: AppTextStyles.body(13),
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
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.forest,
          ),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              AppRouter.go(context, 19, replace: true);
            }
          },
        ),
        title: Text(
          'Capture your skin',
          style: AppTextStyles.body(14),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                24, 24, 24, 35,
              ),
              child: Column(
                children: [
                  Text(
                    'A closer look at your skin',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.display(31),
                  ),

                  const SizedBox(height: 13),

                  Text(
                    'Use natural lighting, remove filters, '
                        'and keep your face clearly visible.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.muted(13),
                  ),

                  const SizedBox(height: 30),

                  Container(
                    width: double.infinity,
                    height: 270,
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: AppColors.sand,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.face_retouching_natural,
                        size: 105,
                        color: AppColors.forest,
                      ),
                    ),
                  ),

                  const SizedBox(height: 26),

                  _buildFeature(
                    Icons.wb_sunny_outlined,
                    'Use bright, even lighting.',
                  ),

                  _buildFeature(
                    Icons.face_outlined,
                    'Keep your entire face visible.',
                  ),

                  _buildFeature(
                    Icons.auto_fix_off_outlined,
                    'Avoid makeup filters and photo effects.',
                  ),

                  const SizedBox(height: 17),

                  if (_error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius:
                        BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.red.shade200,
                        ),
                      ),
                      child: Text(
                        'Camera failed to open. '
                            'Please try again or choose a photo '
                            'from your gallery.',
                        style: AppTextStyles.body(12),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                      _isCapturing ? null : _capturePhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: Text(
                        _isCapturing
                            ? 'Opening camera...'
                            : 'Open camera',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: AppColors.paper,
                        padding: const EdgeInsets.symmetric(
                          vertical: 17,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed:
                      _isCapturing ? null : _openGallery,
                      icon: const Icon(
                        Icons.photo_library_outlined,
                      ),
                      label: const Text('Choose from gallery'),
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

                  const SizedBox(height: 18),

                  Text(
                    'Your photo will only be submitted '
                        'after you review and approve it.',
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
