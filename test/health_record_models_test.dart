import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrial/models/health_measurement.dart';
import 'package:meditrial/models/medical_profile.dart';
import 'package:meditrial/models/medical_visit.dart';

void main() {
  test('family profiles allow unknown birth date and blood group', () {
    final profile = MedicalProfile(
      id: 'family-1',
      ownerUserId: 'owner-1',
      name: 'Family member',
      relationship: 'Parent',
      isPrimary: false,
    );

    final restored = MedicalProfile.fromMap(profile.toMap());

    expect(restored.isPrimary, isFalse);
    expect(restored.relationship, 'Parent');
    expect(restored.dateOfBirth, isNull);
    expect(restored.age, isNull);
    expect(restored.bloodGroup, isEmpty);
  });

  test('visit preserves its date and prescribed medications', () {
    final visit = MedicalVisit(
      id: 'visit-1',
      consultationDate: DateTime(2026, 3, 10),
      reasonForVisit: 'Follow-up',
      prescribedMedications: const ['Medication A'],
    );

    final restored = MedicalVisit.fromMap(visit.id, visit.toMap());

    expect(restored.consultationDate, visit.consultationDate);
    expect(restored.reasonForVisit, 'Follow-up');
    expect(restored.prescribedMedications, ['Medication A']);
  });

  test('blood pressure measurement preserves systolic and diastolic values', () {
    final measurement = HealthMeasurement(
      id: 'measurement-1',
      type: HealthMeasurement.bloodPressure,
      value: 120,
      secondaryValue: 80,
      unit: 'mmHg',
      recordedAt: DateTime(2026, 3, 10),
    );

    final restored = HealthMeasurement.fromMap(
      measurement.id,
      measurement.toMap(),
    );

    expect(restored.value, 120);
    expect(restored.secondaryValue, 80);
    expect(restored.formattedValue, '120/80 mmHg');
    expect(measurement.toMap()['recordedAt'], isA<Timestamp>());
  });
}
