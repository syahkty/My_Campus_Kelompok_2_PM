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

  // 1. Tambah Data Baru dengan VALIDASI
  Future<void> addCourse(CourseModel course) async {
    // Cek apakah ada dokumen dengan 'course_name' yang sama
    final QuerySnapshot result = await _courseRef
        .where('course_name', isEqualTo: course.courseName)
        .get();

    // Jika list docs tidak kosong, berarti nama sudah ada
    if (result.docs.isNotEmpty) {
      throw Exception("Mata kuliah '${course.courseName}' sudah ada!");
    }

    // Jika aman, simpan data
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

  // 4. Update Data dengan VALIDASI (Opsional tapi disarankan)
  Future<void> updateCourse(CourseModel course) async {
    // Cek duplikasi nama, TAPI kecualikan dokumen yang sedang diedit (based on ID)
    final QuerySnapshot result = await _courseRef
        .where('course_name', isEqualTo: course.courseName)
        .get();

    // Kita filter hasil query manual untuk memastikan ID-nya bukan ID course ini sendiri
    // (Kasus: User hanya mengedit jadwal tapi nama matkul tetap sama, itu tidak boleh error)
    final isDuplicate = result.docs.any((doc) => doc.id != course.id);

    if (isDuplicate) {
      throw Exception("Mata kuliah '${course.courseName}' sudah ada!");
    }

    // Kita timpa data lama dengan data baru berdasarkan ID-nya
    await _courseRef.doc(course.id).update(course.toMap());
  }
}