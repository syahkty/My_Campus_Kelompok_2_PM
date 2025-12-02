import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:manajemen_kuliah/models/schedule_model.dart';

class ScheduleController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _user = FirebaseAuth.instance.currentUser;

  CollectionReference get _scheduleRef {
    return _firestore.collection('users').doc(_user!.uid).collection('schedules');
  }

  // Tambah Jadwal
  Future<void> addSchedule(ScheduleModel schedule) async {
    await _scheduleRef.add(schedule.toMap());
  }

  // Ambil Jadwal berdasarkan Hari (Misal: Senin saja)
  Stream<List<ScheduleModel>> getSchedulesByDay(int day) {
    return _scheduleRef
        .where('day', isEqualTo: day)
        .orderBy('start_time') // Urutkan berdasarkan jam mulai
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ScheduleModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Hapus Jadwal
  Future<void> deleteSchedule(String id) async {
    await _scheduleRef.doc(id).delete();
  }

  // FUNGSI BARU: Update Jadwal
  Future<void> updateSchedule(ScheduleModel schedule) async {
    await _scheduleRef.doc(schedule.id).update(schedule.toMap());
  }


}