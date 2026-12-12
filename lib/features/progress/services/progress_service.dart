
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class ProgressService {
  ProgressService._();

  static final instance = ProgressService._();

  final SupabaseClient db = Supabase.instance.client;

  static const bucket = 'skinsync-private';

  String get userId {
    final id = db.auth.currentUser?.id;

    if (id == null) {
      throw StateError(
        'Sign in to use your progress journal.',
      );
    }

    return id;
  }

  Future<List<Map<String, dynamic>>> photos() async {
    final rows = await db
        .from('user_photos')
        .select(
      'id,user_id,kind,storage_path,photo_taken_at,created_at',
    )
        .eq('user_id', userId)
        .eq('kind', 'progress')
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<String> signedPhotoUrl(String path) async {
    return db.storage.from(bucket).createSignedUrl(
      path,
      3600,
    );
  }

  Future<void> uploadProgressPhoto(
      Uint8List bytes,
      DateTime capturedAt,
      ) async {
    final uid = userId;

    if (bytes.isEmpty || bytes.lengthInBytes > 1048576) {
      throw StateError(
        'Choose a photo under 1 MB. Try a lower quality image.',
      );
    }

    final path =
        '$uid/progress_${DateTime.now().microsecondsSinceEpoch}.jpg';

    await db.storage.from(bucket).uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(
        contentType: 'image/jpeg',
        upsert: false,
      ),
    );

    try {
      await db.from('user_photos').insert({
        'user_id': uid,
        'kind': 'progress',
        'storage_path': path,
        'photo_taken_at': capturedAt.toUtc().toIso8601String(),
      });
    } catch (_) {
      try {
        await db.storage.from(bucket).remove([path]);
      } catch (_) {
        // Preserve the original database error.
      }
      rethrow;
    }
  }

  Future<void> deletePhoto(
      Map<String, dynamic> photo,
      ) async {
    final path = photo['storage_path'] as String;

    await db
        .from('user_photos')
        .delete()
        .eq('id', photo['id'])
        .eq('user_id', userId);

    await db.storage.from(bucket).remove([path]);
  }

  Future<List<Map<String, dynamic>>> journals() async {
    final rows = await db
        .from('journal_entries')
        .select(
      'id,user_id,title,body,mood,entry_date,created_at,updated_at',
    )
        .eq('user_id', userId)
        .order('entry_date', ascending: false)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> saveJournal({
    String? id,
    required String title,
    required String body,
    required String mood,
    required DateTime date,
  }) async {
    if (body.trim().isEmpty) {
      throw StateError(
        'Write your reflection before saving.',
      );
    }

    final dateString =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final record = <String, dynamic>{
      'title': title.trim().isEmpty ? null : title.trim(),
      'body': body.trim(),
      'mood': mood,
      'entry_date': dateString,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (id == null) {
      await db.from('journal_entries').insert({
        ...record,
        'user_id': userId,
      });
    } else {
      await db
          .from('journal_entries')
          .update(record)
          .eq('id', id)
          .eq('user_id', userId);
    }
  }

  Future<void> deleteJournal(String id) async {
    await db
        .from('journal_entries')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);
  }
}
