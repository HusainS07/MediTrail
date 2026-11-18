import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/models/medical_profile.dart';

final currentProfileProvider = StreamProvider<MedicalProfile?>((ref) {
  return ref.watch(firebaseServiceProvider).watchCurrentMedicalProfile();
});

final ownedProfilesProvider = StreamProvider<List<MedicalProfile>>((ref) {
  return ref.watch(firebaseServiceProvider).watchOwnedMedicalProfiles();
});

class ProfileController {
  const ProfileController(this._firebaseService);

  final FirebaseService _firebaseService;

  Future<MedicalProfile?> fetchCurrentProfile() async {
    return _firebaseService.fetchCurrentMedicalProfile();
  }

  Future<void> saveProfile(MedicalProfile profile) async {
    await _firebaseService.saveMedicalProfile(profile);
  }

  int profileCompletion(MedicalProfile profile) {
    return profile.completionPercentage;
  }
}
