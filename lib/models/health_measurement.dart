import 'package:cloud_firestore/cloud_firestore.dart';

class HealthMeasurement {
  const HealthMeasurement({
    required this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.recordedAt,
    this.secondaryValue,
    this.notes = '',
  });

  static const bloodPressure = 'bloodPressure';
  static const bloodGlucose = 'bloodGlucose';
  static const weight = 'weight';
  static const heartRate = 'heartRate';
  static const hba1c = 'hbA1c';

  static const types = [bloodPressure, bloodGlucose, weight, heartRate, hba1c];

  final String id;
  final String type;
  final double value;
  final double? secondaryValue;
  final String unit;
  final DateTime recordedAt;
  final String notes;

  String get label => switch (type) {
    bloodPressure => 'Blood pressure',
    bloodGlucose => 'Blood glucose',
    weight => 'Weight',
    heartRate => 'Heart rate',
    hba1c => 'HbA1c',
    _ => 'Measurement',
  };

  String get formattedValue => type == bloodPressure && secondaryValue != null
      ? '${value.toStringAsFixed(0)}/${secondaryValue!.toStringAsFixed(0)} $unit'
      : '${value.toStringAsFixed(type == weight || type == bloodGlucose || type == hba1c ? 1 : 0)} $unit';

  Map<String, dynamic> toMap() => {
    'type': type,
    'value': value,
    'secondaryValue': secondaryValue,
    'unit': unit,
    'recordedAt': Timestamp.fromDate(recordedAt),
    'notes': notes,
  };

  factory HealthMeasurement.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['recordedAt'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : DateTime.tryParse(rawDate?.toString() ?? '');
    return HealthMeasurement(
      id: id,
      type: map['type'] as String? ?? bloodPressure,
      value: (map['value'] as num?)?.toDouble() ?? 0,
      secondaryValue: (map['secondaryValue'] as num?)?.toDouble(),
      unit: map['unit'] as String? ?? '',
      recordedAt: date ?? DateTime.now(),
      notes: map['notes'] as String? ?? '',
    );
  }
}
