class StaffSummary {
  final int id;
  final String employeeCode;
  final String firstName;
  final String lastName;
  final String staffType;
  final String? email;
  final String? primaryPhone;

  StaffSummary({
    required this.id,
    required this.employeeCode,
    required this.firstName,
    required this.lastName,
    required this.staffType,
    this.email,
    this.primaryPhone,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory StaffSummary.fromJson(Map<String, dynamic> json) {
    final contact = json['contact'] as Map<String, dynamic>?;
    return StaffSummary(
      id: json['id'] as int,
      employeeCode: json['employeeCode'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      staffType: json['staffType'] as String? ?? '',
      email: contact?['email'] as String?,
      primaryPhone: contact?['primaryPhone'] as String?,
    );
  }
}

class PageResult<T> {
  final List<T> content;
  final int totalElements;
  final int totalPages;

  PageResult({required this.content, required this.totalElements, required this.totalPages});

  factory PageResult.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) fromJson) {
    final content = (json['content'] as List<dynamic>? ?? [])
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
    return PageResult(
      content: content,
      totalElements: json['totalElements'] as int? ?? content.length,
      totalPages: json['totalPages'] as int? ?? 1,
    );
  }
}
