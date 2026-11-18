import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/config/app_config.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';
import 'package:meditrial/models/medical_document.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final medicalDocumentsProvider =
    FutureProvider.family<List<MedicalDocument>, String>((
      ref,
      profileId,
    ) async {
      final profile = ref.watch(currentProfileProvider).asData?.value;
      final vault = ref.watch(supabaseMedicalVaultServiceProvider);
      if (profile == null || profile.id != profileId || vault == null) {
        return const [];
      }
      return vault.listDocuments(
        ownerUserId: profile.ownerUserId,
        profileId: profile.id,
      );
    });

final supabaseMedicalVaultServiceProvider =
    Provider<SupabaseMedicalVaultService?>((ref) {
      if (!AppConfig.hasSupabaseConfig) {
        return null;
      }
      return SupabaseMedicalVaultService(
        client: Supabase.instance.client,
        auth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
      );
    });

class SupabaseMedicalVaultService {
  SupabaseMedicalVaultService({
    required this._client,
    required this._auth,
    required this._firestore,
  });

  final SupabaseClient _client;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> saveDocument({
    required String ownerUserId,
    required MedicalDocument document,
    required String sourcePath,
  }) async {
    _validateOwner(ownerUserId);
    _validateId(document.profileId, 'profileId');
    _validateId(document.id, 'documentId');
    await _ensureProfileOwnership(ownerUserId, document.profileId);

    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException(
        'The selected document could not be found.',
        sourcePath,
      );
    }

    final bytes = await source.readAsBytes();
    if (bytes.isEmpty) {
      throw StateError('The selected document is empty.');
    }

    final storagePath = '$ownerUserId/${document.profileId}/${document.id}';
    final storedDocument = document.copyWith(storagePath: storagePath);
    final bucket = _client.storage.from(AppConfig.supabaseBucket);

    await bucket.uploadBinary(
      storagePath,
      Uint8List.fromList(bytes),
      fileOptions: FileOptions(contentType: document.mimeType, upsert: false),
    );

    try {
      await _documentReference(
        document.profileId,
        document.id,
      ).set(storedDocument.toMap(), SetOptions(merge: true));
    } catch (error) {
      try {
        await bucket.remove([storagePath]);
      } catch (cleanupError) {
        throw StateError(
          'Document metadata could not be saved ($error), and the uploaded '
          'file could not be removed ($cleanupError).',
        );
      }
      rethrow;
    }
  }

  Future<List<MedicalDocument>> listDocuments({
    required String ownerUserId,
    required String profileId,
  }) async {
    _validateOwner(ownerUserId);
    _validateId(profileId, 'profileId');
    await _ensureProfileOwnership(ownerUserId, profileId);

    final snapshot = await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('documents')
        .orderBy('uploadedAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => MedicalDocument.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<Uint8List> downloadDocument({
    required String ownerUserId,
    required MedicalDocument document,
  }) async {
    _validateOwner(ownerUserId);
    _validateId(document.profileId, 'profileId');
    _validateId(document.id, 'documentId');
    await _ensureProfileOwnership(ownerUserId, document.profileId);
    _validateStoragePath(ownerUserId, document);

    return _client.storage
        .from(AppConfig.supabaseBucket)
        .download(document.storagePath);
  }

  Future<String> createDocumentShareLink({
    required String ownerUserId,
    required MedicalDocument document,
  }) async {
    _validateOwner(ownerUserId);
    _validateId(document.profileId, 'profileId');
    _validateId(document.id, 'documentId');
    await _ensureProfileOwnership(ownerUserId, document.profileId);
    _validateStoragePath(ownerUserId, document);

    return _client.storage
        .from(AppConfig.supabaseBucket)
        .createSignedUrl(document.storagePath, 15 * 60);
  }

  Future<void> deleteDocument({
    required String ownerUserId,
    required String profileId,
    required String documentId,
  }) async {
    _validateOwner(ownerUserId);
    _validateId(profileId, 'profileId');
    _validateId(documentId, 'documentId');
    await _ensureProfileOwnership(ownerUserId, profileId);

    final documentReference = _documentReference(profileId, documentId);
    final snapshot = await documentReference.get();
    if (!snapshot.exists || snapshot.data() == null) {
      return;
    }

    final document = MedicalDocument.fromMap(snapshot.data()!, id: snapshot.id);
    _validateStoragePath(ownerUserId, document);
    await _client.storage.from(AppConfig.supabaseBucket).remove([
      document.storagePath,
    ]);

    try {
      await documentReference.delete();
    } catch (error) {
      throw StateError(
        'The cloud file was removed, but its Firestore record could not be '
        'deleted: $error',
      );
    }
  }

  DocumentReference<Map<String, dynamic>> _documentReference(
    String profileId,
    String documentId,
  ) {
    return _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('documents')
        .doc(documentId);
  }

  Future<void> _ensureProfileOwnership(
    String ownerUserId,
    String profileId,
  ) async {
    final profile = await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .get();
    if (!profile.exists || profile.data()?['ownerUserId'] != ownerUserId) {
      throw StateError('The signed-in user does not own this medical profile.');
    }
  }

  void _validateOwner(String ownerUserId) {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null || currentUserId != ownerUserId) {
      throw StateError(
        'Sign in with the profile owner account to access files.',
      );
    }
    _validateId(ownerUserId, 'ownerUserId');
  }

  void _validateStoragePath(String ownerUserId, MedicalDocument document) {
    final expectedPath = '$ownerUserId/${document.profileId}/${document.id}';
    if (document.storagePath != expectedPath) {
      throw const FormatException('The cloud document path is invalid.');
    }
  }

  void _validateId(String value, String fieldName) {
    if (value.isEmpty || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value)) {
      throw ArgumentError.value(
        value,
        fieldName,
        'Invalid document identifier.',
      );
    }
  }
}
