import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:manajemen_kuliah/models/course_model.dart';
import 'package:manajemen_kuliah/models/task_model.dart';
import 'package:manajemen_kuliah/controllers/course_controller.dart';
import 'package:manajemen_kuliah/controllers/task_controller.dart';
import 'package:manajemen_kuliah/controllers/notification_controller.dart';

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  CourseModel? _selectedCourse;

  // Default Deadline: Besok jam 23:59
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 23, minute: 59);

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Tambah Tugas Baru")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. JUDUL TUGAS
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: "Judul Tugas",
                  prefixIcon: const Icon(Icons.assignment),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                validator: (val) => val!.isEmpty ? "Judul wajib diisi" : null,
              ),

              const SizedBox(height: 15),

              // 2. DESKRIPSI
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Deskripsi / Catatan (Opsional)",
                  alignLabelWithHint: true,
                  prefixIcon: const Icon(Icons.description),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),

              const SizedBox(height: 20),

              // 3. PILIH MATKUL
              const Text("Mata Kuliah", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              StreamBuilder<List<CourseModel>>(
                stream: CourseController().getCourses(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const LinearProgressIndicator();

                  return DropdownButtonFormField<CourseModel>(
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: snapshot.data!.map((course) {
                      return DropdownMenuItem(
                        value: course,
                        child: Text(course.courseName),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedCourse = val),
                    validator: (val) => val == null ? "Pilih mata kuliah" : null,
                    hint: const Text("Pilih Matkul..."),
                  );
                },
              ),
              const SizedBox(height: 20),

              // 4. PILIH DEADLINE (TANGGAL & JAM)
              const Text("Deadline Pengumpulan", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _pickDateTime(),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month, color: Colors.blue),
                      const SizedBox(width: 10),
                      // Tampilkan Tanggal
                      Text(
                        DateFormat('EEEE, d MMM yyyy', 'id_ID').format(_selectedDate),
                        style: const TextStyle(fontSize: 16),
                      ),
                      const Spacer(),
                      const Icon(Icons.access_time, color: Colors.orange),
                      const SizedBox(width: 10),
                      // Tampilkan Jam
                      Text(
                        _selectedTime.format(context),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Simpan Tugas"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Fungsi Helper: Pilih Tanggal lalu Pilih Jam
  Future<void> _pickDateTime() async {
    // 1. Pilih Tanggal
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );

    if (pickedDate != null) {
      // 2. Pilih Jam (Setelah tanggal dipilih)
      if (mounted) {
        final TimeOfDay? pickedTime = await showTimePicker(
          context: context,
          initialTime: _selectedTime,
        );

        if (pickedTime != null) {
          setState(() {
            _selectedDate = pickedDate;
            _selectedTime = pickedTime;
          });
        }
      }
    }
  }

  Future<void> _saveTask() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Gabungkan Tanggal dan Jam menjadi satu DateTime lengkap
      final DateTime finalDeadline = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      final newTask = TaskModel(
        id: '',
        title: _titleController.text,
        description: _descController.text,
        courseId: _selectedCourse!.id,
        courseName: _selectedCourse!.courseName,
        deadline: finalDeadline,
        progress: 0,
      );

      // 1. Simpan ke Database Firestore
      await TaskController().addTask(newTask);

      // 2. JADWALKAN NOTIFIKASI
      // Logika: Notifikasi muncul 1 HARI SEBELUM Deadline, jam 08:00 Pagi.

      // Ambil tanggal deadline, set jam ke 08:00
      DateTime reminderDate = DateTime(
          finalDeadline.year,
          finalDeadline.month,
          finalDeadline.day,
          8, 0 // Jam 08:00
      ).subtract(const Duration(days: 1)); // Mundur 1 Hari (H-1)

      // Cek validasi waktu (hanya jadwalkan jika waktu pengingat belum lewat)
      if (reminderDate.isAfter(DateTime.now())) {

        int notifId = DateTime.now().millisecondsSinceEpoch ~/ 1000;

        await NotificationController().scheduleNotification(
          id: notifId,
          title: "Ingat! Besok Deadline Tugas ⏰",
          body: "Tugas '${newTask.title}' (${newTask.courseName}) kumpul besok. Cek progresmu!",
          scheduledDate: reminderDate,
        );

        print("✅ Notifikasi H-1 dijadwalkan untuk: $reminderDate");
      }
      // Opsional: Tambahan notifikasi 1 jam sebelum deadline jika deadline hari ini
      else if (finalDeadline.isAfter(DateTime.now())) {
        // Jika H-1 sudah lewat (misal deadline hari ini), ingatkan saja sekarang/nanti
      }

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Tugas berhasil disimpan & diingatkan!")),
        );
      }
    }
  }
}