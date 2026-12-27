enum UserRole {
  superAdmin,
  schoolAdmin,
  principal,
  teaching,
  nonTeaching,
  student,
  parent,
  unknown;

  static UserRole fromApi(String value) {
    switch (value) {
      case 'SUPER_ADMIN':
        return UserRole.superAdmin;
      case 'SCHOOL_ADMIN':
        return UserRole.schoolAdmin;
      case 'PRINCIPAL':
        return UserRole.principal;
      case 'TEACHING':
        return UserRole.teaching;
      case 'NON_TEACHING':
        return UserRole.nonTeaching;
      case 'STUDENT':
        return UserRole.student;
      case 'PARENT':
        return UserRole.parent;
      default:
        return UserRole.unknown;
    }
  }

  String get apiValue {
    switch (this) {
      case UserRole.superAdmin:
        return 'SUPER_ADMIN';
      case UserRole.schoolAdmin:
        return 'SCHOOL_ADMIN';
      case UserRole.principal:
        return 'PRINCIPAL';
      case UserRole.teaching:
        return 'TEACHING';
      case UserRole.nonTeaching:
        return 'NON_TEACHING';
      case UserRole.student:
        return 'STUDENT';
      case UserRole.parent:
        return 'PARENT';
      case UserRole.unknown:
        return '';
    }
  }

  bool get isTeacher => this == UserRole.teaching || this == UserRole.nonTeaching;
  bool get isParent => this == UserRole.parent;

  /// TEACHING and NON_TEACHING share the staff home screen, but their
  /// backend permission templates diverge a lot (attendance marking,
  /// marks entry, homework, parent messages and posting announcements
  /// are TEACHING-only) -- screens that gate on one specific permission
  /// must check this, not the broader [isTeacher].
  bool get isTeachingStaff => this == UserRole.teaching;

  /// The StaffType value this role maps to ("TEACHING" or "NON_TEACHING"),
  /// used to look up the matching row in GET /api/v1/staff/type/{staffType}.
  String get staffType => this == UserRole.nonTeaching ? 'NON_TEACHING' : 'TEACHING';
}

/// GET /api/auth/me -- resolves staffId/parentId server-side from the
/// logged-in user's own Staff/Parent link, so the app no longer has to
/// guess a teacher's staffId by matching employeeCode against username.
class CurrentUser {
  final int? staffId;
  final int? parentId;

  CurrentUser({this.staffId, this.parentId});

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    return CurrentUser(
      staffId: json['staffId'] as int?,
      parentId: json['parentId'] as int?,
    );
  }
}

class LoginResult {
  final String accessToken;
  final String refreshToken;
  final bool mustChangePassword;
  final int userId;
  final String username;
  final UserRole role;
  final int? schoolId;
  final String? schoolName;

  LoginResult({
    required this.accessToken,
    required this.refreshToken,
    required this.mustChangePassword,
    required this.userId,
    required this.username,
    required this.role,
    this.schoolId,
    this.schoolName,
  });

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      mustChangePassword: json['mustChangePassword'] as bool? ?? false,
      userId: json['userId'] as int,
      username: json['username'] as String,
      role: UserRole.fromApi(json['role'] as String),
      schoolId: json['schoolId'] as int?,
      schoolName: json['schoolName'] as String?,
    );
  }
}
