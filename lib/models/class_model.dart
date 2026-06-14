class ClassModel {
  final String id;
  final String name;
  final String code;
  final String instructorId;
  final String? department;
  final DateTime schedule;
  final String? room;
  final List<String> studentIds;
  final DateTime createdAt;

  ClassModel({
    required this.id,
    required this.name,
    required this.code,
    required this.instructorId,
    this.department,
    required this.schedule,
    this.room,
    required this.studentIds,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'instructorId': instructorId,
      'department': department,
      'schedule': schedule.millisecondsSinceEpoch,
      'room': room,
      'studentIds': studentIds,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory ClassModel.fromMap(Map<String, dynamic> map) {
    return ClassModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      code: map['code'] ?? '',
      instructorId: map['instructorId'] ?? '',
      department: map['department'],
      schedule: DateTime.fromMillisecondsSinceEpoch(map['schedule']),
      room: map['room'],
      studentIds: List<String>.from(map['studentIds'] ?? []),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
    );
  }
}