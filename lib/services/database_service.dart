import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/class_model.dart';
import '../models/attendance_model.dart';
import '../models/user_model.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Class Management
  Future<void> createClass(ClassModel classModel) async {
    await _firestore
        .collection('classes')
        .doc(classModel.id)
        .set(classModel.toMap());
  }

  Future<void> updateClass(ClassModel classModel) async {
    await _firestore
        .collection('classes')
        .doc(classModel.id)
        .update(classModel.toMap());
  }

  Future<void> deleteClass(String classId) async {
    await _firestore.collection('classes').doc(classId).delete();
  }

  Future<List<ClassModel>> getInstructorClasses(String instructorId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('classes')
        .where('instructorId', isEqualTo: instructorId)
        .get();

    final classes = snapshot.docs
        .map((doc) => ClassModel.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
    
    classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return classes;
  }

  Future<ClassModel?> getClassById(String classId) async {
    DocumentSnapshot snapshot = await _firestore
        .collection('classes')
        .doc(classId)
        .get();

    if (snapshot.exists) {
      return ClassModel.fromMap(snapshot.data() as Map<String, dynamic>);
    }
    return null;
  }

  Future<List<ClassModel>> getStudentClasses(List<String> classIds) async {
    if (classIds.isEmpty) return [];

    QuerySnapshot snapshot = await _firestore
        .collection('classes')
        .where('id', whereIn: classIds)
        .get();

    return snapshot.docs
        .map((doc) => ClassModel.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
    // Use default sorting (or add manual sorting if needed later)
  }

  Stream<List<ClassModel>> getInstructorClassesStream(String instructorId) {
    return _firestore
        .collection('classes')
        .where('instructorId', isEqualTo: instructorId)
        .snapshots()
        .map((snapshot) {
      final classes = snapshot.docs
          .map((doc) => ClassModel.fromMap(doc.data()))
          .toList();
      classes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return classes;
    });
  }

  Stream<List<ClassModel>> getStudentClassesStream(List<String> classIds) {
    if (classIds.isEmpty) return Stream.value([]);

    final limitedIds = classIds.length > 10 ? classIds.sublist(0, 10) : classIds;

    return _firestore
        .collection('classes')
        .where('id', whereIn: limitedIds)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ClassModel.fromMap(doc.data()))
          .toList();
    });
  }

  // Attendance Management
  Future<void> markAttendance(AttendanceModel attendance) async {
    await _firestore
        .collection('attendance')
        .doc(attendance.id)
        .set(attendance.toMap());
  }

  Future<void> markMultipleAttendance(List<AttendanceModel> attendanceList) async {
    WriteBatch batch = _firestore.batch();

    for (var attendance in attendanceList) {
      DocumentReference ref = _firestore
          .collection('attendance')
          .doc(attendance.id);
      batch.set(ref, attendance.toMap());
    }

    await batch.commit();
  }

  Future<List<AttendanceModel>> getClassAttendance(String classId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('attendance')
        .where('classId', isEqualTo: classId)
        .get();

    final attendance = snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
        
    attendance.sort((a, b) => b.date.compareTo(a.date));
    return attendance;
  }

  Stream<List<AttendanceModel>> getLiveAttendance(String classId, DateTime date) {
    // Start of day
    DateTime start = DateTime(date.year, date.month, date.day);
    // End of day
    DateTime end = DateTime(date.year, date.month, date.day, 23, 59, 59);

    return _firestore
        .collection('attendance')
        .where('classId', isEqualTo: classId)
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AttendanceModel.fromMap(doc.data()))
          .toList();
    });
  }

  Future<List<AttendanceModel>> getStudentAttendance(
      String studentId, String classId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('attendance')
        .where('studentId', isEqualTo: studentId)
        .where('classId', isEqualTo: classId)
        .get();

    final attendance = snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
        
    attendance.sort((a, b) => b.date.compareTo(a.date));
    return attendance;
  }

  Future<Map<String, dynamic>> generateAttendanceReport(String classId) async {
    List<AttendanceModel> attendanceList = await getClassAttendance(classId);

    Map<String, Map<String, int>> studentStats = {};

    for (var attendance in attendanceList) {
      if (!studentStats.containsKey(attendance.studentId)) {
        studentStats[attendance.studentId] = {
          'present': 0,
          'absent': 0,
          'total': 0,
        };
      }

      int weight = attendance.sessionNumber ?? 1;

      if (attendance.status == 'present') {
        studentStats[attendance.studentId]!['present'] =
            studentStats[attendance.studentId]!['present']! + weight;
      } else if (attendance.status == 'absent') {
        studentStats[attendance.studentId]!['absent'] =
            studentStats[attendance.studentId]!['absent']! + weight;
      }
      
      // We don't track late anymore as per requirement

      studentStats[attendance.studentId]!['total'] =
          studentStats[attendance.studentId]!['total']! + weight;
    }

    // Calculate total weighted classes
    // Group by timestamp (unique event) and take the sessionNumber (weight)
    Map<int, int> eventWeights = {};
    for (var a in attendanceList) {
      int timestamp = a.date.millisecondsSinceEpoch;
      int weight = a.sessionNumber ?? 1;
      // Assume all records for same timestamp have same weight.
      eventWeights[timestamp] = weight;
    }
    int totalWeightedClasses = eventWeights.values.fold(0, (sum, w) => sum + w);

    return {
      'attendanceList': attendanceList,
      'studentStats': studentStats,
      'totalClasses': totalWeightedClasses,
    };
  }

  // User Management
  Future<void> updateUserEnrolledClasses(
      String userId, List<String> classIds) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .update({'enrolledClasses': classIds});
  }

  Future<List<Map<String, dynamic>>> getUsersByIds(List<String> userIds) async {
    if (userIds.isEmpty) return [];

    // Firestore 'whereIn' is limited to 10 items. We need to chunk if more.
    List<Map<String, dynamic>> users = [];
    
    // Chunking logic
    for (var i = 0; i < userIds.length; i += 10) {
      var end = (i + 10 < userIds.length) ? i + 10 : userIds.length;
      var chunk = userIds.sublist(i, end);

      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .where('uid', whereIn: chunk)
          .get();

      users.addAll(snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>));
    }

    return users;
  }

  Stream<UserModel?> getUserStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    });
  }

  Future<void> joinClass(String classCode, String studentId) async {
    // 1. Find the class by code
    QuerySnapshot classSnapshot = await _firestore
        .collection('classes')
        .where('code', isEqualTo: classCode)
        .limit(1)
        .get();

    if (classSnapshot.docs.isEmpty) {
      throw Exception('Class not found with code: $classCode');
    }

    DocumentSnapshot classDoc = classSnapshot.docs.first;
    String classId = classDoc.id;

    // 2. Run transaction to update both class and user
    await _firestore.runTransaction((transaction) async {
      DocumentReference classRef = _firestore.collection('classes').doc(classId);
      DocumentReference userRef = _firestore.collection('users').doc(studentId);

      DocumentSnapshot classSnapshot = await transaction.get(classRef);
      DocumentSnapshot userSnapshot = await transaction.get(userRef);

      if (!classSnapshot.exists || !userSnapshot.exists) {
        throw Exception('Class or User does not exist');
      }

      List<String> currentStudents =
          List<String>.from(classSnapshot['studentIds'] ?? []);
      List<String> enrolledClasses =
          List<String>.from(userSnapshot['enrolledClasses'] ?? []);

      // Check if already enrolled
      if (currentStudents.contains(studentId)) {
        throw Exception('Student already enrolled in this class');
      }

      // Update lists
      currentStudents.add(studentId);
      enrolledClasses.add(classId);

      // Commit updates
      transaction.update(classRef, {'studentIds': currentStudents});
      transaction.update(userRef, {'enrolledClasses': enrolledClasses});
    });
  }
}