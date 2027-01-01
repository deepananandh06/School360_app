class StudentSummary {
  final int id;
  final String admissionNumber;
  final String firstName;
  final String? lastName;
  final String status;
  final String? gender;
  final String? dateOfBirth;
  final String? bloodGroup;
  final List<StudentDocument> documents;

  StudentSummary({
    required this.id,
    required this.admissionNumber,
    required this.firstName,
    this.lastName,
    required this.status,
    this.gender,
    this.dateOfBirth,
    this.bloodGroup,
    this.documents = const [],
  });

  String get fullName => [firstName, lastName].where((e) => e != null && e.isNotEmpty).join(' ');

  factory StudentSummary.fromJson(Map<String, dynamic> json) {
    return StudentSummary(
      id: json['id'] as int,
      admissionNumber: json['admissionNumber'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String?,
      status: json['status'] as String? ?? '',
      gender: json['gender'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      bloodGroup: json['bloodGroup'] as String?,
      documents: (json['documents'] as List<dynamic>? ?? [])
          .map((e) => StudentDocument.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// A document on file for a student (birth certificate, Aadhar, etc.),
/// embedded in the student record returned by GET /api/v1/students/my-children.
/// There is no upload endpoint for parents -- documents are added by the
/// school, this is read-only here.
class StudentDocument {
  final int id;
  final String documentType;
  final String documentName;
  final String fileUrl;
  final DateTime? uploadedAt;

  StudentDocument({
    required this.id,
    required this.documentType,
    required this.documentName,
    required this.fileUrl,
    this.uploadedAt,
  });

  String get typeLabel => documentType.replaceAll('_', ' ');

  factory StudentDocument.fromJson(Map<String, dynamic> json) {
    return StudentDocument(
      id: json['id'] as int,
      documentType: json['documentType'] as String? ?? 'OTHER',
      documentName: json['documentName'] as String? ?? '',
      fileUrl: json['fileUrl'] as String? ?? '',
      uploadedAt: json['uploadedAt'] != null ? DateTime.tryParse(json['uploadedAt'] as String) : null,
    );
  }
}
