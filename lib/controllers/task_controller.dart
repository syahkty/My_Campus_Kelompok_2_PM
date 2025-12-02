import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:manajemen_kuliah/models/task_model.dart';

class TaskController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _user = FirebaseAuth.instance.currentUser;

  CollectionReference get _taskRef {
    return _firestore.collection('users').doc(_user!.uid).collection('tasks');
  }

  // 1. CARI UID TEMAN BERDASARKAN EMAIL
  Future<String?> findUserUidByEmail(String email) async {
    try {
      // Mencari di collection 'users' dimana field 'email' == input
      // ...
      final querySnapshot = await _firestore
          .collection('users')
      // Pastikan pencarian konsisten (biasanya email di google login disimpan lowercase)
          .where('email', isEqualTo: email.toLowerCase()) // <--- Tambahkan .toLowerCase()
          .limit(1)
          .get();
      // ...

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.id; // Kembalikan UID teman
      }
      return null; // Tidak ketemu
    } catch (e) {
      print("Error cari teman: $e");
      return null;
    }
  }

  // 2. KIRIM TUGAS KE INBOX TEMAN
  Future<void> shareTaskToFriend({
    required String friendUid,
    required String senderName, // Nama kamu
    required TaskModel task,
  }) async {
    // Masukkan ke inbox teman
    await _firestore.collection('users').doc(friendUid).collection('inbox').add({
      'from_name': senderName,
      'sent_at': FieldValue.serverTimestamp(),
      // Data Tugas yang dikopi:
      'title': task.title,
      'description': task.description,
      'course_name': task.courseName, // Kita kirim nama matkulnya saja (teks)
      'deadline': Timestamp.fromDate(task.deadline),
      'subtasks': task.subtasks.map((s) => s.toMap()).toList(),
      'progress': 0, // Reset progress buat teman (biar dia kerjain dari awal)
      'is_completed': false,
    });
  }

  // 3. TERIMA TUGAS DARI INBOX (Pindahkan ke Tasks saya)
  Future<void> acceptTaskFromInbox(String inboxId, Map<String, dynamic> data) async {
    // 1. Tambahkan ke koleksi 'tasks' saya
    // Note: Kita harus cari courseId di akun saya yg namanya sama,
    // tapi untuk simpelnya, kita kosongkan courseId dulu atau buat logika pencocokan nanti.
    // Di sini kita anggap courseId kosong, nanti user bisa edit sendiri.

    await _taskRef.add({
      'title': data['title'],
      'description': data['description'],
      'course_id': '', // Kosongkan dulu, biar user pilih ulang / edit
      'course_name': data['course_name'],
      'deadline': data['deadline'], // Timestamp dari firebase
      'is_completed': false,
      'progress': 0,
      'subtasks': data['subtasks'] ?? [],
    });

    // 2. Hapus dari Inbox (karena sudah diterima)
    await _firestore
        .collection('users')
        .doc(_user!.uid)
        .collection('inbox')
        .doc(inboxId)
        .delete();
  }

  // 4. TOLAK TUGAS (Hapus dari Inbox saja)
  Future<void> rejectTask(String inboxId) async {
    await _firestore
        .collection('users')
        .doc(_user!.uid)
        .collection('inbox')
        .doc(inboxId)
        .delete();
  }

  // 1. Tambah Tugas
  Future<void> addTask(TaskModel task) async {
    await _taskRef.add(task.toMap());
  }

  // 2. Ambil Tugas (Diurutkan dari Deadline terdekat)
  Stream<List<TaskModel>> getTasks({bool isCompleted = false}) {
    return _taskRef
        .where('is_completed', isEqualTo: isCompleted) // Filter Selesai/Belum
        .orderBy('deadline') // Yang deadline-nya dekat muncul duluan
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return TaskModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // 3. Ubah Status Selesai/Belum (Centang)
  Future<void> toggleTaskStatus(String id, bool currentStatus) async {
    await _taskRef.doc(id).update({
      'is_completed': !currentStatus,
    });
  }

  // 4. Hapus Tugas
  Future<void> deleteTask(String id) async {
    await _taskRef.doc(id).delete();
  }

  Future<void> updateTaskData(String taskId, double progress, List<Subtask> subtasks) async {
    await _taskRef.doc(taskId).update({
      'progress': progress,
      'subtasks': subtasks.map((s) => s.toMap()).toList(),
    });
  }

  // FUNGSI BARU: Update Judul & Deskripsi
  Future<void> updateTaskText(String taskId, String newTitle, String newDesc) async {
    await _taskRef.doc(taskId).update({
      'title': newTitle,
      'description': newDesc,
    });
  }
}