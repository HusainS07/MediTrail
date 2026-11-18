import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/models/health_measurement.dart';
import 'package:meditrial/models/medical_visit.dart';

final visitsProvider = StreamProvider.family<List<MedicalVisit>, String>((
  ref,
  profileId,
) {
  return ref.watch(firebaseServiceProvider).watchVisits(profileId);
});

final measurementsProvider =
    StreamProvider.family<List<HealthMeasurement>, String>((ref, profileId) {
      return ref.watch(firebaseServiceProvider).watchMeasurements(profileId);
    });
