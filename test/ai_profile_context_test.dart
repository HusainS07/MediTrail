import 'package:flutter_test/flutter_test.dart';
import 'package:meditrial/features/ai/application/ai_service.dart';
import 'package:meditrial/models/medical_profile.dart';

void main() {
  test(
    'AI context includes relevant health details but excludes identifiers',
    () {
      final profile = MedicalProfile(
        id: 'profile-id',
        ownerUserId: 'owner-id',
        name: 'Riya Sharma',
        dateOfBirth: DateTime(1997, 4, 11),
        gender: 'Female',
        bloodGroup: 'O+',
        height: 165,
        weight: 60,
        allergies: ['Penicillin'],
        conditions: ['Asthma'],
        medications: ['Vitamin D'],
        dietaryPreferences: 'Vegetarian',
        emergencyContact: '+91 98765 43210',
      );

      final context = buildAiProfileContext(profile);

      expect(context['ageYears'], profile.age);
      expect(context['allergies'], ['Penicillin']);
      expect(context['conditions'], ['Asthma']);
      expect(context['medications'], ['Vitamin D']);
      expect(context['dietaryPreferences'], 'Vegetarian');
      expect(context.containsKey('name'), isFalse);
      expect(context.containsKey('ownerUserId'), isFalse);
      expect(context.containsKey('emergencyContact'), isFalse);
      expect(context.containsKey('dateOfBirth'), isFalse);
    },
  );
}
