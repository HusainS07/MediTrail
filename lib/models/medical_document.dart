import 'package:cloud_firestore/cloud_firestore.dart';

class MedicalDocument {
  MedicalDocument({
    required this.id,
    required this.profileId,
    required this.title,
    required this.category,
    required this.originalFileName,
    required this.storagePath,
    required this.mimeType,
    required this.fileSizeBytes,
    required this.uploadedAt,
    this.downloadUrl,
    this.documentDate,
    this.doctorName,
    this.description,
  });

  final String id;
  final String profileId;
  final String title;
  final String category;
  final String originalFileName;
  final String storagePath;
  final String mimeType;
  final int fileSizeBytes;
  final DateTime uploadedAt;
  final String? downloadUrl;
  final DateTime? documentDate;
  final String? doctorName;
  final String? description;

  MedicalDocument copyWith({String? storagePath}) {
    return MedicalDocument(
      id: id,
      profileId: profileId,
      title: title,
      category: category,
      originalFileName: originalFileName,
      storagePath: storagePath ?? this.storagePath,
      mimeType: mimeType,
      fileSizeBytes: fileSizeBytes,
      uploadedAt: uploadedAt,
      downloadUrl: downloadUrl,
      documentDate: documentDate,
      doctorName: doctorName,
      description: description,
    );
  }

  static const String prescription = 'Prescription';
  static const String bloodReport = 'Blood Report';
  static const String labReport = 'Laboratory Report';
  static const String radiology = 'Radiology and Scans';
  static const String dischargeSummary = 'Discharge Summary';
  static const String other = 'Other';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'profileId': profileId,
      'title': title,
      'category': category,
      'originalFileName': originalFileName,
      'storagePath': storagePath,
      'mimeType': mimeType,
      'fileSizeBytes': fileSizeBytes,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'downloadUrl': downloadUrl,
      'documentDate': documentDate != null
          ? Timestamp.fromDate(documentDate!)
          : null,
      'doctorName': doctorName,
      'description': description,
    };
  }

  factory MedicalDocument.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    DateTime? parseDate(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      }
      if (value is String) {
        return DateTime.tryParse(value);
      }
      return null;
    }

    return MedicalDocument(
      id: id,
      profileId: map['profileId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? other,
      originalFileName: map['originalFileName'] as String? ?? '',
      storagePath: map['storagePath'] as String? ?? '',
      mimeType: map['mimeType'] as String? ?? 'application/octet-stream',
      fileSizeBytes: (map['fileSizeBytes'] as num?)?.toInt() ?? 0,
      uploadedAt: parseDate(map['uploadedAt']) ?? DateTime.now(),
      downloadUrl: map['downloadUrl'] as String?,
      documentDate: parseDate(map['documentDate']),
      doctorName: map['doctorName'] as String?,
      description: map['description'] as String?,
    );
  }
}
