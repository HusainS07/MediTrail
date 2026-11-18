import 'package:flutter_test/flutter_test.dart';
import 'package:meditrial/models/medical_profile.dart';

void main() {
  group('MedicalProfile', () {
    test('profile completion is calculated correctly', () {
      final profile = MedicalProfile(
        id: 'p1',
        ownerUserId: 'u1',
        name: 'Riya Sharma',
        dateOfBirth: DateTime(1997, 4, 11),
        bloodGroup: 'O+',
        allergies: ['Penicillin'],
        conditions: ['Asthma'],
        medications: ['Vitamin D'],
        emergencyContact: '+91 98765 43210',
      );

      expect(profile.completionPercentage, greaterThanOrEqualTo(75));
      expect(profile.validationErrors(), isEmpty);
    });

    test('missing required fields are reported', () {
      final profile = MedicalProfile(
        id: 'p2',
        ownerUserId: 'u2',
        name: '',
        dateOfBirth: DateTime.fromMillisecondsSinceEpoch(0),
        bloodGroup: '',
      );

      expect(profile.validationErrors(), contains('Full name is required.'));
      expect(profile.validationErrors(), contains('Blood group is required.'));
    });

    test('dietary preferences round-trip through profile storage', () {
      final profile = MedicalProfile(
        id: 'p3',
        ownerUserId: 'u3',
        name: 'Sam',
        dietaryPreferences: 'Vegetarian, low sodium',
      );

      final restored = MedicalProfile.fromMap(profile.toMap());

      expect(restored.dietaryPreferences, 'Vegetarian, low sodium');
    });
  });
}
