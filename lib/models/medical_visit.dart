import 'package:cloud_firestore/cloud_firestore.dart';

class MedicalVisit {
  const MedicalVisit({
    required this.id,
    required this.consultationDate,
    this.doctorName = '',
    this.facilityName = '',
    this.reasonForVisit = '',
    this.diagnosis = '',
    this.prescribedMedications = const [],
    this.doctorNotes = '',
  });

  final String id;
  final DateTime consultationDate;
  final String doctorName;
  final String facilityName;
  final String reasonForVisit;
  final String diagnosis;
  final List<String> prescribedMedications;
  final String doctorNotes;

  Map<String, dynamic> toMap() => {
    'consultationDate': Timestamp.fromDate(consultationDate),
    'doctorName': doctorName,
    'facilityName': facilityName,
    'reasonForVisit': reasonForVisit,
    'diagnosis': diagnosis,
    'prescribedMedications': prescribedMedications,
    'doctorNotes': doctorNotes,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory MedicalVisit.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['consultationDate'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : DateTime.tryParse(rawDate?.toString() ?? '');
    return MedicalVisit(
      id: id,
      consultationDate: date ?? DateTime.now(),
      doctorName: map['doctorName'] as String? ?? '',
      facilityName: map['facilityName'] as String? ?? '',
      reasonForVisit: map['reasonForVisit'] as String? ?? '',
      diagnosis: map['diagnosis'] as String? ?? '',
      prescribedMedications: List<String>.from(
        map['prescribedMedications'] ?? const [],
      ),
      doctorNotes: map['doctorNotes'] as String? ?? '',
    );
  }
}
