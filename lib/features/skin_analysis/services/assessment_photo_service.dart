
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class AssessmentPhoto {
  const AssessmentPhoto({
    required this.id,
    required this.assessmentId,
    required this.storagePath,
    required this.createdAt,
    required this.signedUrl,
  });

  final String id;
  final String assessmentId;
  final String storagePath;
  final DateTime createdAt;
  final String signedUrl;
}

class AssessmentPhotoService {
  AssessmentPhotoService({
    SupabaseClient? client,
  }) : _client = client ?? Supabase.instance.client;

  static const bucket = 'skinsync-assessment-photos';

  final SupabaseClient _client;

  String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    return user.id;
  }

  String _generatePhotoId() {
    final random = Random.secure();

    return List<int>.generate(
      16,
          (_) => random.nextInt(256),
    ).map(
          (value) => value.toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<String> savePhoto({
    required String assessmentId,
    required Uint8List photoBytes,
    String contentType = 'image/jpeg',
  }) async {
    if (photoBytes.isEmpty ||
        photoBytes.length > 10485760) {
      throw ArgumentError(
        'Photo must be between 1 byte and 10 MB.',
      );
    }

    final extension = switch (contentType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/jpeg' => 'jpg',
      _ => throw ArgumentError(
        'Unsupported image format.',
      ),
    };

    final userId = _userId;
    final photoId = _generatePhotoId();

    final storagePath =
        '$userId/$assessmentId/$photoId.$extension';

    final storage = _client.storage.from(bucket);

    await storage.uploadBinary(
      storagePath,
      photoBytes,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    try {
      await _client.from('assessment_photos').insert({
        'id': photoIdToUuid(photoId),
        'assessment_id': assessmentId,
        'user_id': userId,
        'storage_path': storagePath,
      });
    } catch (_) {
      // Avoid an orphaned image if metadata insertion fails.
      await storage.remove([storagePath]);
      rethrow;
    }

    return storagePath;
  }

  String photoIdToUuid(String hex) {
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  Future<List<AssessmentPhoto>> getPhotos(
      String assessmentId,
      ) async {
    final userId = _userId;

    final rows = await _client
        .from('assessment_photos')
        .select(
      'id, assessment_id, storage_path, created_at',
    )
        .eq('user_id', userId)
        .eq('assessment_id', assessmentId)
        .order('created_at');

    final results = <AssessmentPhoto>[];

    for (final row in rows) {
      final path = row['storage_path'] as String;

      final signedUrl = await _client.storage
          .from(bucket)
          .createSignedUrl(path, 300);

      results.add(
        AssessmentPhoto(
          id: row['id'] as String,
          assessmentId:
          row['assessment_id'] as String,
          storagePath: path,
          createdAt: DateTime.parse(
            row['created_at'] as String,
          ),
          signedUrl: signedUrl,
        ),
      );
    }

    return results;
  }
}
