import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/errors/class_exceptions.dart';
import '../models/class_model.dart';
import 'class_remote_data_source.dart';

/// Cloud Firestore implementation of [ClassRemoteDataSource].
///
/// Persists courses in `classes/{classId}` and student enrollments via
/// `FieldValue.arrayUnion` on `enrolledStudentIds`.
class FirestoreClassRemoteDataSource implements ClassRemoteDataSource {
  final FirebaseFirestore _firestore;

  FirestoreClassRemoteDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _classes =>
      _firestore.collection('classes');

  @override
  Future<ClassModel> createClass(ClassModel model) async {
    final docRef = model.id.trim().isNotEmpty
        ? _classes.doc(model.id.trim())
        : _classes.doc();

    final created = ClassModel(
      id: docRef.id,
      name: model.name,
      courseCode: model.courseCode,
      description: model.description,
      joinCode: model.joinCode,
      teacherId: model.teacherId,
      teacherName: model.teacherName,
      enrolledStudentIds: model.enrolledStudentIds,
      createdAt: model.createdAt,
      isActive: model.isActive,
      room: model.room,
      schedule: model.schedule,
      term: model.term,
    );

    await docRef.set({
      'classId': created.id,
      'name': created.name,
      'code': created.courseCode,
      'courseCode': created.courseCode,
      'description': created.description,
      'joinCode': created.joinCode,
      'teacherId': created.teacherId,
      'teacherName': created.teacherName,
      'room': created.room,
      'schedule': created.schedule,
      'term': created.term,
      'isActive': created.isActive,
      'enrolledStudentIds': created.enrolledStudentIds,
      'createdAt': Timestamp.fromDate(created.createdAt),
    });

    return created;
  }

  @override
  Future<List<ClassModel>> getTeacherClasses(String teacherId) async {
    final snapshot = await _classes
        .where('teacherId', isEqualTo: teacherId)
        .get();
    return snapshot.docs.map(_fromDoc).toList();
  }

  /// Real-time stream of all classes belonging to [teacherId].
  Stream<List<ClassModel>> watchTeacherClasses(String teacherId) {
    return _classes
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) => snap.docs.map(_fromDoc).toList());
  }

  /// Real-time stream of a single class document [classId].
  Stream<ClassModel?> watchClassById(String classId) {
    return _classes.doc(classId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return _fromDoc(doc);
    });
  }

  /// Queries all classes where [studentId] is in `enrolledStudentIds`.
  Future<List<ClassModel>> getStudentClasses(String studentId) async {
    final snapshot = await _classes
        .where('enrolledStudentIds', arrayContains: studentId)
        .get();
    return snapshot.docs.map(_fromDoc).toList();
  }

  @override
  Future<ClassModel?> getClassById(String classId) async {
    final doc = await _classes.doc(classId).get();
    if (!doc.exists || doc.data() == null) return null;
    return _fromDoc(doc);
  }

  @override
  Future<ClassModel?> getClassByJoinCode(String joinCode) async {
    final normalized = joinCode.trim().toUpperCase();
    final snapshot = await _classes
        .where('joinCode', isEqualTo: normalized)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return _fromDoc(snapshot.docs.first);
  }

  @override
  Future<void> joinClass({
    required String classId,
    required String studentId,
  }) async {
    final docRef = _classes.doc(classId);
    final doc = await docRef.get();
    if (!doc.exists || doc.data() == null) {
      throw const ClassNotFoundException();
    }
    final existing = _fromDoc(doc);
    if (!existing.isActive) {
      throw const ClassNotActiveException();
    }
    if (existing.enrolledStudentIds.contains(studentId)) {
      throw const StudentAlreadyEnrolledException();
    }

    await docRef.update({
      'enrolledStudentIds': FieldValue.arrayUnion([studentId]),
    });
  }

  @override
  Future<bool> isStudentEnrolled({
    required String classId,
    required String studentId,
  }) async {
    final existing = await getClassById(classId);
    if (existing == null) return false;
    return existing.enrolledStudentIds.contains(studentId);
  }

  ClassModel _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : DateTime.now();

    return ClassModel(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      courseCode: (data['code'] ?? data['courseCode'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      joinCode: (data['joinCode'] ?? '').toString(),
      teacherId: (data['teacherId'] ?? '').toString(),
      teacherName: (data['teacherName'] ?? '').toString(),
      enrolledStudentIds: (data['enrolledStudentIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      createdAt: createdAt,
      isActive: data['isActive'] as bool? ?? true,
      room: (data['room'] ?? '').toString(),
      schedule: (data['schedule'] ?? '').toString(),
      term: (data['term'] ?? '').toString(),
    );
  }
}
