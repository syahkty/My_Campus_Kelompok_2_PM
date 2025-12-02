import 'package:flutter/material.dart';
import 'package:manajemen_kuliah/models/schedule_model.dart';
import 'package:manajemen_kuliah/controllers/schedule_controller.dart';
import 'package:manajemen_kuliah/views/schedule/add_schedule_page.dart';

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Kita punya 7 Hari
    final List<String> days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    // Dapatkan hari ini (1=Senin, 7=Minggu) untuk otomatis membuka tab hari ini
    int todayIndex = DateTime.now().weekday - 1;

    return DefaultTabController(
      length: 7,
      initialIndex: todayIndex, // Otomatis buka tab hari ini
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Jadwal Kuliah"),
          bottom: TabBar(
            isScrollable: true, // Agar tab bisa digeser jika layar sempit
            tabs: days.map((day) => Tab(text: day)).toList(),
          ),
        ),
        body: const TabBarView(
          children: [
            ScheduleList(day: 1), // Senin
            ScheduleList(day: 2), // Selasa
            ScheduleList(day: 3), // Rabu
            ScheduleList(day: 4), // Kamis
            ScheduleList(day: 5), // Jumat
            ScheduleList(day: 6), // Sabtu
            ScheduleList(day: 7), // Minggu
          ],
        ),
        // Tombol Tambah Jadwal pindah ke sini
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddSchedulePage()),
            );
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

// Widget Khusus untuk Menampilkan List per Hari
class ScheduleList extends StatelessWidget {
  final int day;
  const ScheduleList({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ScheduleModel>>(
      stream: ScheduleController().getSchedulesByDay(day),
      builder: (context, snapshot) {
        // 1. Cek Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // 2. CEK ERROR (Tambahan Baru)
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                "Terjadi Kesalahan:\n${snapshot.error}",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        // 3. Cek Data Kosong
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 10),
                Text(
                  "Tidak ada kuliah hari ini",
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ],
            ),
          );
        }

        // ... kode listview (tidak berubah) ...

        List<ScheduleModel> schedules = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: schedules.length,
          itemBuilder: (context, index) {
            final schedule = schedules[index];
            final Color color = Color(int.parse(schedule.colorCode));

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  // Kolom Waktu (Kiri)
                  Column(
                    children: [
                      Text(
                        schedule.startTime,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Container(
                        width: 2,
                        height: 30,
                        color: Colors.grey[300],
                      ),
                      Text(
                        schedule.endTime,
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(width: 15),

                  // Kartu Mata Kuliah (Kanan)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1), // Warna transparan
                        border: Border(
                          left: BorderSide(color: color, width: 5), // Garis tebal di kiri
                        ),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(10),
                          bottomRight: Radius.circular(10),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            schedule.courseName,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(Icons.location_on, size: 14, color: color),
                              const SizedBox(width: 5),
                              Text(schedule.room, style: TextStyle(color: color)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // EDIT
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddSchedulePage(schedule: schedule), // Kirim data lama
                            ),
                          );
                        },
                      ),
                      // HAPUS
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                        onPressed: () {
                          // Bisa tambah dialog konfirmasi di sini
                          ScheduleController().deleteSchedule(schedule.id);
                        },
                      ),
                    ],
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }
}