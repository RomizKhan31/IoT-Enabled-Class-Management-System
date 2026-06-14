class UserModel {
  final String uid;
  final String email;
  final String name;
  final String role; // 'instructor' or 'student'
  final String? department;
  final String? studentId;
  final String? instructorId;
  final List<String> enrolledClasses;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.department,
    this.studentId,
    this.instructorId,
    this.enrolledClasses = const [],
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'role': role,
      'department': department,
      'studentId': studentId,
      'instructorId': instructorId,
      'enrolledClasses': enrolledClasses,
      'createdAt': createdAt?.millisecondsSinceEpoch,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      role: map['role'] ?? '',
      department: map['department'],
      studentId: map['studentId'],
      instructorId: map['instructorId'],
      enrolledClasses: List<String>.from(map['enrolledClasses'] ?? []),
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : null,
    );
  }
}