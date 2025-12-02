import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:manajemen_kuliah/models/course_model.dart';

class CourseController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _user = FirebaseAuth.instance.currentUser;

  // Mendapatkan referensi koleksi 'courses' milik user yang sedang login
  CollectionReference get _courseRef {
    return _firestore
        .collection('users')
        .doc(_user!.uid)
        .collection('courses');
  }

  // 1. Tambah Data Baru
  Future<void> addCourse(CourseModel course) async {
    await _courseRef.add(course.toMap());
  }

  // 2. Ambil Data (Live Update / Stream)
  Stream<List<CourseModel>> getCourses() {
    return _courseRef.orderBy('course_name').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return CourseModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // 3. Hapus Data
  Future<void> deleteCourse(String id) async {
    await _courseRef.doc(id).delete();
  }

  // FUNGSI BARU: Update Mata Kuliah
  Future<void> updateCourse(CourseModel course) async {
    // Kita timpa data lama dengan data baru berdasarkan ID-nya
    await _courseRef.doc(course.id).update(course.toMap());
  }
}