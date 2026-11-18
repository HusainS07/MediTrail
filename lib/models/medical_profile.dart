import 'package:cloud_firestore/cloud_firestore.dart';

class MedicalProfile {
  MedicalProfile({
    required this.id,
    required this.ownerUserId,
    required this.name,
    this.dateOfBirth,
    this.gender,
    this.bloodGroup = '',
    this.height,
    this.weight,
    this.allergies = const [],
    this.conditions = const [],
    this.medications = const [],
    this.dietaryPreferences = '',
    this.emergencyContact,
    this.relationship,
    this.isPrimary = true,
    this.isArchived = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerUserId;
  final String name;
  final DateTime? dateOfBirth;
  final String? gender;
  final String bloodGroup;
  final double? height;
  final double? weight;
  final List<String> allergies;
  final List<String> conditions;
  final List<String> medications;
  final String dietaryPreferences;
  final String? emergencyContact;
  final String? relationship;
  final bool isPrimary;
  final bool isArchived;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int? get age {
    final birthDate = dateOfBirth;
    if (birthDate == null) {
      return null;
    }
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  bool get isComplete =>
      name.trim().isNotEmpty &&
      bloodGroup.trim().isNotEmpty &&
      dateOfBirth != null;

  int get completionPercentage {
    final fields = [
      name.trim().isNotEmpty,
      bloodGroup.trim().isNotEmpty,
      dateOfBirth != null,
      gender != null && gender!.trim().isNotEmpty,
      allergies.isNotEmpty,
      conditions.isNotEmpty,
      medications.isNotEmpty,
      dietaryPreferences.trim().isNotEmpty,
      emergencyContact != null && emergencyContact!.trim().isNotEmpty,
    ];

    final filled = fields.where((field) => field).length;
    return ((filled / fields.length) * 100).round();
  }

  List<String> validationErrors() {
    final errors = <String>[];
    if (name.trim().isEmpty) {
      errors.add('Full name is required.');
    }
    if (bloodGroup.trim().isEmpty) {
      errors.add('Blood group is required.');
    }
    if (dateOfBirth == null) {
      errors.add('Date of birth is required.');
    }
    return errors;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerUserId': ownerUserId,
      'name': name,
      'dateOfBirth': dateOfBirth != null
          ? Timestamp.fromDate(dateOfBirth!)
          : null,
      'gender': gender,
      'bloodGroup': bloodGroup,
      'height': height,
      'weight': weight,
      'allergies': allergies,
      'conditions': conditions,
      'medications': medications,
      'dietaryPreferences': dietaryPreferences,
      'emergencyContact': emergencyContact,
      'relationship': relationship,
      'isPrimary': isPrimary,
      'isArchived': isArchived,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory MedicalProfile.fromMap(Map<String, dynamic> map) {
    final rawDateOfBirth = map['dateOfBirth'];
    return MedicalProfile(
      id: map['id'] as String? ?? '',
      ownerUserId: map['ownerUserId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      dateOfBirth: rawDateOfBirth is Timestamp
          ? rawDateOfBirth.toDate()
          : DateTime.tryParse(rawDateOfBirth?.toString() ?? ''),
      gender: map['gender'] as String?,
      bloodGroup: map['bloodGroup'] as String? ?? '',
      height: (map['height'] is num) ? (map['height'] as num).toDouble() : null,
      weight: (map['weight'] is num) ? (map['weight'] as num).toDouble() : null,
      allergies: List<String>.from(map['allergies'] ?? const []),
      conditions: List<String>.from(map['conditions'] ?? const []),
      medications: List<String>.from(map['medications'] ?? const []),
      dietaryPreferences: map['dietaryPreferences'] as String? ?? '',
      emergencyContact: map['emergencyContact'] as String?,
      relationship: map['relationship'] as String?,
      isPrimary: map['isPrimary'] as bool? ?? true,
      isArchived: map['isArchived'] as bool? ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  MedicalProfile copyWith({
    String? id,
    String? ownerUserId,
    String? name,
    DateTime? dateOfBirth,
    String? gender,
    String? bloodGroup,
    double? height,
    double? weight,
    List<String>? allergies,
    List<String>? conditions,
    List<String>? medications,
    String? dietaryPreferences,
    String? emergencyContact,
    String? relationship,
    bool? isPrimary,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MedicalProfile(
      id: id ?? this.id,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      name: name ?? this.name,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      allergies: allergies ?? this.allergies,
      conditions: conditions ?? this.conditions,
      medications: medications ?? this.medications,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      relationship: relationship ?? this.relationship,
      isPrimary: isPrimary ?? this.isPrimary,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
