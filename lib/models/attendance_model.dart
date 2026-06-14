class AttendanceModel {
  final String id;
  final String classId;
  final String studentId;
  final DateTime date;
  final String status; // 'present', 'absent', 'late'
  final DateTime? checkInTime;
  final String? location;
  final String? remarks;
  final int? sessionNumber;

  AttendanceModel({
    required this.id,
    required this.classId,
    required this.studentId,
    required this.date,
    required this.status,
    this.checkInTime,
    this.location,
    this.remarks,
    this.sessionNumber,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'classId': classId,
      'studentId': studentId,
      'date': date.millisecondsSinceEpoch,
      'status': status,
      'checkInTime': checkInTime?.millisecondsSinceEpoch,
      'location': location,
      'remarks': remarks,
      'sessionNumber': sessionNumber,
    };
  }

  factory AttendanceModel.fromMap(Map<String, dynamic> map) {
    return AttendanceModel(
      id: map['id'] ?? '',
      classId: map['classId'] ?? '',
      studentId: map['studentId'] ?? '',
      date: DateTime.fromMillisecondsSinceEpoch(map['date']),
      status: map['status'] ?? 'absent',
      checkInTime: map['checkInTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['checkInTime'])
          : null,
      location: map['location'],
      remarks: map['remarks'],
      sessionNumber: map['sessionNumber'],
    );
  }
}