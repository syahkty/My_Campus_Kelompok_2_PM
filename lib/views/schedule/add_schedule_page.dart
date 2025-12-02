import 'package:flutter/material.dart';
import 'package:manajemen_kuliah/models/course_model.dart';
import 'package:manajemen_kuliah/models/schedule_model.dart';
import 'package:manajemen_kuliah/controllers/course_controller.dart';
import 'package:manajemen_kuliah/controllers/schedule_controller.dart';
import 'package:manajemen_kuliah/controllers/notification_controller.dart';

class AddSchedulePage extends StatefulWidget {
  final ScheduleModel? schedule; // Parameter Opsional
  const AddSchedulePage({super.key, this.schedule});

  @override
  State<AddSchedulePage> createState() => _AddSchedulePageState();
}

class _AddSchedulePageState extends State<AddSchedulePage> {
  final _formKey = GlobalKey<FormState>();
  CourseModel? _selectedCourse;
  int _selectedDay = 1;
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  bool _isLoading = false;
  bool _isEditMode = false;

  final List<String> _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

  @override
  void initState() {
    super.initState();
    if (widget.schedule != null) {
      _isEditMode = true;
      _selectedDay = widget.schedule!.day;

      // Parse Jam String "08:00" menjadi TimeOfDay
      _startTime = _parseTime(widget.schedule!.startTime);
      _endTime = _parseTime(widget.schedule!.endTime);

      // Khusus _selectedCourse, kita set manual nanti di StreamBuilder
      // karena kita butuh object CourseModel yang lengkap
    }
  }

  TimeOfDay _parseTime(String timeString) {
    final parts = timeString.split(":");
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditMode ? "Edit Jadwal" : "Tambah Jadwal")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Pilih Mata Kuliah", style: TextStyle(fontWeight: FontWeight.bold)),
              StreamBuilder<List<CourseModel>>(
                stream: CourseController().getCourses(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  List<CourseModel> courses = snapshot.data!;

                  // LOGIKA PENTING DROPDOWN EDIT
                  // Jika Edit Mode, kita cari course yang ID-nya sama dengan jadwal lama
                  if (_isEditMode && _selectedCourse == null) {
                    try {
                      _selectedCourse = courses.firstWhere((c) => c.id == widget.schedule!.courseId);
                    } catch (e) {
                      // Jika course sudah dihapus, biarkan null
                    }
                  }

                  return DropdownButtonFormField<CourseModel>(
                    value: _selectedCourse,
                    items: courses.map((c) => DropdownMenuItem(value: c, child: Text(c.courseName))).toList(),
                    onChanged: (val) => setState(() => _selectedCourse = val),
                    hint: const Text("Pilih Matkul..."),
                    validator: (val) => val == null ? "Wajib dipilih" : null,
                  );
                },
              ),
              const SizedBox(height: 20),

              const Text("Pilih Hari", style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButtonFormField<int>(
                value: _selectedDay,
                items: List.generate(7, (index) => DropdownMenuItem(value: index + 1, child: Text(_days[index]))),
                onChanged: (val) => setState(() => _selectedDay = val!),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(child: _buildTimePicker("Jam Mulai", _startTime, (t) => setState(() => _startTime = t))),
                  const SizedBox(width: 15),
                  Expanded(child: _buildTimePicker("Jam Selesai", _endTime, (t) => setState(() => _endTime = t))),
                ],
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveSchedule,
                  child: Text(_isEditMode ? "Simpan Perubahan" : "Simpan Jadwal"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimePicker(String label, TimeOfDay time, Function(TimeOfDay) onPicked) {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(context: context, initialTime: time);
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        child: Text(time.format(context)),
      ),
    );
  }

  Future<void> _saveSchedule() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Format Jam String (tetap untuk database)
      String formatTime(TimeOfDay t) => "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";

      // 1. Simpan ke Database (Seperti Biasa)
      ScheduleModel schedule = ScheduleModel(
        id: _isEditMode ? widget.schedule!.id : '',
        courseId: _selectedCourse!.id,
        courseName: _selectedCourse!.courseName,
        room: _selectedCourse!.room,
        day: _selectedDay,
        startTime: formatTime(_startTime),
        endTime: formatTime(_endTime),
        colorCode: _selectedCourse!.colorCode,
      );

      if (_isEditMode) {
        await ScheduleController().updateSchedule(schedule);
      } else {
        await ScheduleController().addSchedule(schedule);
      }

      // ========================================================
      // 2. PASANG NOTIFIKASI MINGGUAN (BARU)
      // ========================================================

      // Kita set pengingat 15 MENIT SEBELUM jam masuk
      // Konversi TimeOfDay ke menit total, kurangi 15, lalu balikin ke Jam:Menit
      int totalMinutes = (_startTime.hour * 60) + _startTime.minute;
      int reminderMinutes = totalMinutes - 15; // <--- Kurangi 15 menit

      // Handle jika jadwalnya jam 00:10 (dikurang 15 jadi minus) -> abaikan kasus ekstrem ini dulu
      if (reminderMinutes >= 0) {
        int notifHour = reminderMinutes ~/ 60;
        int notifMinute = reminderMinutes % 60;

        // Buat ID unik berdasarkan kombinasi Hari + Jam (biar tidak bentrok)
        int notifId = int.parse("${_selectedDay}${_startTime.hour}${_startTime.minute}");

        await NotificationController().scheduleWeeklyNotification(
          id: notifId,
          title: "Kuliah Segera Dimulai! 🎓",
          body: "${_selectedCourse!.courseName} di Ruang ${_selectedCourse!.room} masuk jam ${formatTime(_startTime)}",
          day: _selectedDay,     // 1=Senin
          hour: notifHour,       // Jam Notifikasi (H-15 menit)
          minute: notifMinute,   // Menit Notifikasi
        );
      }
      // ========================================================

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Jadwal disimpan & Notifikasi Mingguan aktif!")),
        );
      }
    }
  }
}