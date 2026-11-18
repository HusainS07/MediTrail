import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/models/health_measurement.dart';
import 'package:meditrial/models/medical_profile.dart';
import 'package:meditrial/models/medical_visit.dart';

final firebaseServiceProvider = Provider<FirebaseService>((ref) {
  return FirebaseService();
});

class FirebaseService {
  FirebaseService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> createUserWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> saveMedicalProfile(MedicalProfile profile) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != profile.ownerUserId) {
      throw StateError(
        'Sign in with the profile owner account to save this profile.',
      );
    }
    final profileDoc = _firestore.collection('medicalProfiles').doc(profile.id);
    await profileDoc.set(profile.toMap(), SetOptions(merge: true));
  }

  Future<MedicalProfile?> fetchMedicalProfile(String profileId) async {
    final snapshot = await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .get();
    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }
    return MedicalProfile.fromMap({...snapshot.data()!, 'id': snapshot.id});
  }

  Future<MedicalProfile?> fetchCurrentMedicalProfile() async {
    final profiles = await fetchOwnedMedicalProfiles();
    for (final profile in profiles) {
      if (profile.isPrimary && !profile.isArchived) {
        return profile;
      }
    }
    return null;
  }

  Stream<MedicalProfile?> watchCurrentMedicalProfile() {
    return watchOwnedMedicalProfiles().map((profiles) {
      for (final profile in profiles) {
        if (profile.isPrimary && !profile.isArchived) {
          return profile;
        }
      }
      return null;
    });
  }

  Future<List<MedicalProfile>> fetchOwnedMedicalProfiles() async {
    final user = _auth.currentUser;
    if (user == null) {
      return [];
    }

    final snapshot = await _firestore
        .collection('medicalProfiles')
        .where('ownerUserId', isEqualTo: user.uid)
        .get();
    return _sortProfiles(
      snapshot.docs.map(
        (doc) => MedicalProfile.fromMap({...doc.data(), 'id': doc.id}),
      ),
    );
  }

  Stream<List<MedicalProfile>> watchOwnedMedicalProfiles() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(const []);
    }
    return _firestore
        .collection('medicalProfiles')
        .where('ownerUserId', isEqualTo: user.uid)
        .snapshots()
        .map(
          (snapshot) => _sortProfiles(
            snapshot.docs.map(
              (doc) => MedicalProfile.fromMap({...doc.data(), 'id': doc.id}),
            ),
          ),
        );
  }

  List<MedicalProfile> _sortProfiles(Iterable<MedicalProfile> profiles) {
    final sorted = profiles.toList();
    sorted.sort((a, b) {
      if (a.isPrimary != b.isPrimary) {
        return a.isPrimary ? -1 : 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return sorted;
  }

  Future<void> saveFamilyProfile(MedicalProfile profile) async {
    if (profile.isPrimary || profile.relationship?.trim().isNotEmpty != true) {
      throw ArgumentError(
        'A family profile needs a relationship and cannot be primary.',
      );
    }
    await saveMedicalProfile(profile);
  }

  Future<void> archiveFamilyProfile(String profileId) async {
    final profile = await _assertOwnsProfile(profileId);
    if (profile.isPrimary) {
      throw StateError('The primary profile cannot be archived.');
    }
    await _firestore.collection('medicalProfiles').doc(profileId).update({
      'isArchived': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> restoreFamilyProfile(String profileId) async {
    final profile = await _assertOwnsProfile(profileId);
    if (profile.isPrimary) {
      throw StateError('The primary profile does not need to be restored.');
    }
    await _firestore.collection('medicalProfiles').doc(profileId).update({
      'isArchived': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<MedicalVisit>> watchVisits(String profileId) {
    if (_auth.currentUser == null) {
      return Stream.value(const []);
    }
    return _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('visits')
        .orderBy('consultationDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MedicalVisit.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> saveVisit(String profileId, MedicalVisit visit) async {
    await _assertOwnsProfile(profileId);
    await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('visits')
        .doc(visit.id)
        .set(visit.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteVisit(String profileId, String visitId) async {
    await _assertOwnsProfile(profileId);
    await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('visits')
        .doc(visitId)
        .delete();
  }

  Stream<List<HealthMeasurement>> watchMeasurements(String profileId) {
    if (_auth.currentUser == null) {
      return Stream.value(const []);
    }
    return _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('measurements')
        .orderBy('recordedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => HealthMeasurement.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> saveMeasurement(
    String profileId,
    HealthMeasurement measurement,
  ) async {
    await _assertOwnsProfile(profileId);
    await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('measurements')
        .doc(measurement.id)
        .set(measurement.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteMeasurement(String profileId, String measurementId) async {
    await _assertOwnsProfile(profileId);
    await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .collection('measurements')
        .doc(measurementId)
        .delete();
  }

  Future<MedicalProfile> _assertOwnsProfile(String profileId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to manage health records.');
    }
    final snapshot = await _firestore
        .collection('medicalProfiles')
        .doc(profileId)
        .get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null || data['ownerUserId'] != user.uid) {
      throw StateError('You do not have access to this health profile.');
    }
    return MedicalProfile.fromMap({...data, 'id': snapshot.id});
  }
}
