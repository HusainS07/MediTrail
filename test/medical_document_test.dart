import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrial/models/medical_document.dart';

void main() {
  test('document metadata round-trips Firestore timestamps', () {
    final uploadedAt = DateTime.utc(2026, 11, 18, 12);
    final document = MedicalDocument(
      id: 'document-1',
      profileId: 'profile-1',
      title: 'Blood test',
      category: MedicalDocument.bloodReport,
      originalFileName: 'report.pdf',
      storagePath: 'user-1/profile-1/document-1',
      mimeType: 'application/pdf',
      fileSizeBytes: 1200,
      uploadedAt: uploadedAt,
      documentDate: DateTime.utc(2026, 11, 17),
    );

    final map = document.toMap();
    final restored = MedicalDocument.fromMap(map, id: document.id);

    expect(map['uploadedAt'], isA<Timestamp>());
    expect(
      restored.uploadedAt.millisecondsSinceEpoch,
      uploadedAt.millisecondsSinceEpoch,
    );
    expect(
      restored.documentDate?.millisecondsSinceEpoch,
      DateTime.utc(2026, 11, 17).millisecondsSinceEpoch,
    );
  });
}
