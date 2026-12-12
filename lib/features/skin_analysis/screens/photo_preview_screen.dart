
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../services/assessment_photo_service.dart';

class PhotoPreviewScreen extends StatefulWidget {
  const PhotoPreviewScreen({super.key});

  @override
  State<PhotoPreviewScreen> createState() =>
      _PhotoPreviewScreenState();
}

class _PhotoPreviewScreenState
    extends State<PhotoPreviewScreen> {
  final SupabaseClient supabase =
      Supabase.instance.client;

  final AssessmentPhotoService photoService =
  AssessmentPhotoService();

  Uint8List? photoBytes;

  String mimeType = 'image/jpeg';
  String? assessmentId;

  bool isSubmitting = false;
  bool hasConsent = false;
  bool isInitialized = false;
  bool photoSaved = false;

  String? errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (isInitialized) return;
    isInitialized = true;

    final arguments =
        ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final rawBytes = arguments['photoBytes'];

      if (rawBytes is Uint8List) {
        photoBytes = rawBytes;
      } else if (rawBytes is List<int>) {
        photoBytes = Uint8List.fromList(rawBytes);
      }

      final contentType =
      arguments['mimeType']?.toString();

      if (contentType != null &&
          contentType.isNotEmpty) {
        mimeType = contentType;
      }

      assessmentId =
          arguments['assessmentId']?.toString();
    }

    if (photoBytes == null ||
        photoBytes!.isEmpty) {
      errorMessage =
      'No photo was received. Please take or '
          'upload a photo first.';
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void retakePhoto() {
    if (isSubmitting) return;

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      AppRouter.go(
        context,
        18,
        replace: true,
      );
    }
  }

  /// Requests an authenticated assessment from the
  /// SkinSync Supabase Edge Function.
  ///
  /// Expected response:
  /// {
  ///   "assessmentId": "uuid"
  /// }
  ///
  /// The Edge Function must create and own the
  /// assessment record before returning its ID.
  Future<String> startAssessment(
      Uint8List bytes,
      ) async {
    final session = supabase.auth.currentSession;

    if (session == null) {
      throw StateError(
        'Please sign in before starting an assessment.',
      );
    }

    final response = await supabase.functions.invoke(
      'skin-assessment',
      body: {
        'action': 'analyze',
        'imageBase64': base64Encode(bytes),
        'mimeType': mimeType,
      },
    );

    final data = response.data;

    if (data is! Map) {
      throw const FormatException(
        'The assessment service returned '
            'an invalid response.',
      );
    }

    final result = Map<String, dynamic>.from(data);

    final id = (
        result['assessmentId'] ??
            result['assessment_id']
    )?.toString();

    if (id == null || id.isEmpty) {
      throw const FormatException(
        'The assessment service did not '
            'return an assessment ID.',
      );
    }

    return id;
  }

  Future<void> submitPhoto() async {
    if (isSubmitting) return;

    final bytes = photoBytes;

    if (bytes == null || bytes.isEmpty) {
      showMessage('Please select a photo first.');
      return;
    }

    if (bytes.length > 10485760) {
      showMessage(
        'Photo exceeds 10 MB. Please use '
            'a smaller image.',
      );
      return;
    }

    if (!hasConsent) {
      showMessage(
        'Please agree to photo processing first.',
      );
      return;
    }

    if (supabase.auth.currentUser == null) {
      showMessage(
        'Your session has expired. Please log in.',
      );
      return;
    }

    setState(() {
      isSubmitting = true;
      errorMessage = null;
    });

    try {
      // If the camera/upload screen passes an
      // assessment ID, reuse that assessment.
      //
      // Otherwise, ask the Edge Function to
      // create the assessment and process the photo.
      assessmentId ??= await startAssessment(bytes);

      // Preserve the photo permanently in the
      // private Supabase Storage bucket and insert
      // its metadata into assessment_photos.
      //
      // Do not upload twice when retrying after
      // a later navigation failure.
      if (!photoSaved) {
        await photoService.savePhoto(
          assessmentId: assessmentId!,
          photoBytes: bytes,
          contentType: mimeType,
        );

        photoSaved = true;
      }

      if (!mounted) return;

      // Screen 21 polls the saved assessment
      // until questions or results are ready.
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/screen/21',
            (route) => false,
        arguments: {
          'assessmentId': assessmentId,
        },
      );
    } on FunctionException catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage =
        'AI assessment service error: $error';
      });
    } on StorageException catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage =
        'Photo storage failed: ${error.message}';
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage =
        'Could not save photo history: '
            '${error.message}';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage =
        'Unable to submit assessment: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  Widget buildPhotoPreview() {
    final bytes = photoBytes;

    if (bytes == null || bytes.isEmpty) {
      return Container(
        height: 330,
        decoration: BoxDecoration(
          color: AppColors.mist,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.forest,
            size: 70,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 390,
        width: double.infinity,
        color: AppColors.mist,
        child: Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, error, stackTrace) {
            return const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: AppColors.forest,
                size: 65,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget buildGuidanceCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColors.sand,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: AppColors.forest,
                size: 21,
              ),
              const SizedBox(width: 10),
              Text(
                'Before you continue',
                style: AppTextStyles.label(13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Make sure your face is clearly visible, '
                'the photo has good lighting, and no '
                'beauty filters have been applied.',
            style: AppTextStyles.muted(13),
          ),
          const SizedBox(height: 12),
          Text(
            'AI-generated results are general '
                'skincare observations, not a medical '
                'diagnosis.',
            style: AppTextStyles.muted(12),
          ),
        ],
      ),
    );
  }

  Widget buildError() {
    final message = errorMessage;

    if (message == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.red.shade200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.redAccent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body(12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final validPhoto =
        photoBytes != null &&
            photoBytes!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.cream,

      // No five-tab menu until initial setup.
      bottomNavigationBar: null,

      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: isSubmitting
              ? null
              : () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          'Photo preview',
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
              padding: const EdgeInsets.fromLTRB(
                24,
                20,
                24,
                34,
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'Does this look right?',
                    style: AppTextStyles.display(32),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Check your photo before '
                        'starting your personalized '
                        'skin assessment.',
                    style: AppTextStyles.muted(13),
                  ),

                  const SizedBox(height: 24),

                  buildPhotoPreview(),

                  const SizedBox(height: 22),

                  buildGuidanceCard(),

                  const SizedBox(height: 20),

                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.forest,
                    controlAffinity:
                    ListTileControlAffinity.leading,
                    value: hasConsent,
                    onChanged: isSubmitting
                        ? null
                        : (value) {
                      setState(() {
                        hasConsent = value ?? false;
                      });
                    },
                    title: Text(
                      'I agree to have this photo '
                          'processed by the AI service '
                          'and stored privately in SkinSync '
                          'for assessment history.',
                      style: AppTextStyles.body(12),
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (errorMessage != null) ...[
                    buildError(),
                    const SizedBox(height: 20),
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: validPhoto &&
                          hasConsent &&
                          !isSubmitting
                          ? submitPhoto
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: AppColors.paper,
                        disabledBackgroundColor:
                        AppColors.mist,
                        padding:
                        const EdgeInsets.symmetric(
                          vertical: 17,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        'Analyze my skin',
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed:
                      isSubmitting ? null : retakePhoto,
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                      ),
                      label: const Text(
                        'Retake photo',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.forest,
                        padding:
                        const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  Center(
                    child: Text(
                      'Your photo is private and '
                          'available only to your account '
                          'under the configured access rules.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.muted(11),
                    ),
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
