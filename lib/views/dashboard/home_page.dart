import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:manajemen_kuliah/models/schedule_model.dart';
import 'package:manajemen_kuliah/controllers/auth_controller.dart';
import 'package:manajemen_kuliah/controllers/schedule_controller.dart';
import 'package:manajemen_kuliah/views/auth/login_page.dart';
import 'package:intl/intl.dart';
import 'package:manajemen_kuliah/models/task_model.dart';
import 'package:manajemen_kuliah/controllers/task_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../course/course_list_page.dart';
import '../schedule/add_schedule_page.dart';
import '../schedule/schedule_page.dart';
import '../settings/settings_page.dart';
import '../tasks/inbox_page.dart';
import '../tasks/task_detail_page.dart';
import '../tasks/task_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final User? user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. HEADER
                _buildHeader(),

                const SizedBox(height: 30),

                // 2. SLIDER JADWAL (SUDAH DIPISAH KE WIDGET SENDIRI)
                // Ini kuncinya: Widget ini punya state sendiri, jadi kalau digeser
                // dia tidak akan me-refresh halaman utama (Daftar Tugas aman).
                const ScheduleCarousel(),

                const SizedBox(height: 25),

                // 3. WIDGET TUGAS TERDEKAT
                _buildUpcomingTasks(),

                const SizedBox(height: 25),

                // 4. MENU GRID
                Text(
                  "Menu Utama",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 15),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  children: [
                    _buildMenuCard(
                        context: context,
                        icon: Icons.book,
                        color: Colors.orange,
                        title: "Mata Kuliah",
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CourseListPage()))
                    ),
                    _buildMenuCard(
                        context: context,
                        icon: Icons.calendar_today,
                        color: Colors.purple,
                        title: "Jadwal Kuliah",
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchedulePage()))
                    ),
                    _buildMenuCard(
                        context: context,
                        icon: Icons.task,
                        color: Colors.green,
                        title: "Daftar Tugas",
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TaskPage()))
                    ),
                    _buildMenuCard(
                        context: context,
                        icon: Icons.settings,
                        color: Colors.grey,
                        title: "Pengaturan",
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()))
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // WIDGET HEADER PROFIL (DIPERBAIKI)
  Widget _buildHeader() {
    return Row(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundImage: user?.photoURL != null
              ? NetworkImage(user!.photoURL!)
              : null,
          child: user?.photoURL == null
              ? const Icon(Icons.person, size: 30)
              : null,
        ),
        const SizedBox(width: 15),

        // === TAMBAHKAN WIDGET 'Expanded' DI SINI ===
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Halo, ${user?.displayName?.split(' ')[0] ?? 'Mahasiswa'}!",
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis, // Biar kalau nama kepanjangan jadi titik-titik
                maxLines: 1,
              ),
              Text(
                "Siap belajar apa hari ini?",
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
        // ===========================================

        const SizedBox(width: 10), // Jarak sedikit sebelum tombol

        // Tombol Inbox
        // === TOMBOL INBOX DENGAN BADGE ===
        StreamBuilder<QuerySnapshot>(
          // Mendengarkan perubahan data di folder 'inbox' secara langsung
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .collection('inbox')
              .snapshots(),
          builder: (context, snapshot) {
            // Hitung jumlah pesan
            int inboxCount = 0;
            if (snapshot.hasData) {
              inboxCount = snapshot.data!.docs.length;
            }

            return IconButton(
              // Widget Badge otomatis membuat bulatan merah
              icon: Badge(
                isLabelVisible: inboxCount > 0, // Hanya muncul jika ada pesan (> 0)
                label: Text(
                    '$inboxCount',
                    style: const TextStyle(color: Colors.white)
                ),
                backgroundColor: Colors.red,
                child: const Icon(Icons.mail_outline, color: Colors.blue),
              ),
              onPressed: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InboxPage())
                );
              },
            );
          },
        ),

        // Tombol Logout
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.red),
          onPressed: () async {
            await AuthController().signOut();
            if (mounted) {
              Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => const LoginPage()));
            }
          },
        )
      ],
    );
  }

  Widget _buildMenuCard({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 3),
              )
            ]),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 10),
            Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  // WIDGET TUGAS TERDEKAT
  Widget _buildUpcomingTasks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Tugas Segera Tenggat",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<TaskModel>>(
          stream: TaskController().getTasks(isCompleted: false),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Center(
                  child: Text("Hore! Tidak ada tugas mendesak 🎉"),
                ),
              );
            }
            final tasks = snapshot.data!.take(3).toList();
            return Column(
              children: tasks.map((task) {
                final daysLeft = task.deadline.difference(DateTime.now()).inDays;
                Color dateColor = daysLeft < 3 ? Colors.red : Colors.grey;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => TaskDetailPage(task: task)),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(
                          children: [
                            Container(
                              height: 45, width: 45,
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.assignment_outlined, color: Colors.orange),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    task.courseName,
                                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(5),
                                          child: LinearProgressIndicator(
                                            value: task.progress / 100,
                                            backgroundColor: Colors.grey.withOpacity(0.2),
                                            color: _getProgressColor(task.progress),
                                            minHeight: 5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "${task.progress.toInt()}%",
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey[600]),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  DateFormat('d MMM').format(task.deadline),
                                  style: TextStyle(color: dateColor, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  daysLeft < 0 ? "Lewat" : (daysLeft == 0 ? "Hari ini" : "$daysLeft hari"),
                                  style: TextStyle(color: dateColor, fontSize: 10),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Color _getProgressColor(double progress) {
    if (progress < 30) return Colors.red;
    if (progress < 70) return Colors.orange;
    return Colors.green;
  }
}

// =================================================================
// WIDGET TERPISAH UNTUK SLIDER JADWAL
// Supaya saat digeser, tidak me-reload seluruh halaman (State Terpisah)
// =================================================================
class ScheduleCarousel extends StatefulWidget {
  const ScheduleCarousel({super.key});

  @override
  State<ScheduleCarousel> createState() => _ScheduleCarouselState();
}

class _ScheduleCarouselState extends State<ScheduleCarousel> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    int todayDay = DateTime.now().weekday;
    int tomorrowDay = DateTime.now().add(const Duration(days: 1)).weekday;

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView(
            controller: _controller,
            onPageChanged: (index) {
              // setState di sini HANYA menggambar ulang _ScheduleCarouselState
              // TIDAK menggambar ulang _HomePageState
              setState(() => _currentIndex = index);
            },
            children: [
              _buildScheduleCard(
                context: context,
                title: "Jadwal Hari Ini",
                dayIndex: todayDay,
                color: [Colors.blue, Colors.blueAccent],
                icon: Icons.today,
              ),
              _buildScheduleCard(
                context: context,
                title: "Jadwal Besok",
                dayIndex: tomorrowDay,
                color: [Colors.orange, Colors.deepOrange],
                icon: Icons.event,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Indikator Titik
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(2, (index) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _currentIndex == index
                    ? Colors.blue
                    : Colors.grey.withOpacity(0.5),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildScheduleCard({
    required BuildContext context,
    required String title,
    required int dayIndex,
    required List<Color> color,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: color,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color[0].withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SchedulePage()));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text("Lihat Semua", style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              )
            ],
          ),
          const SizedBox(height: 15),
          Expanded(
            child: StreamBuilder<List<ScheduleModel>>(
              stream: ScheduleController().getSchedulesByDay(dayIndex),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.white));
                }
                final schedules = snapshot.data ?? [];
                if (schedules.isEmpty) {
                  return const Center(
                    child: Text(
                      "Tidak ada jadwal kuliah",
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }
                return ListView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: schedules.length > 2 ? 2 : schedules.length,
                  itemBuilder: (context, index) {
                    final schedule = schedules[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              schedule.startTime,
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              schedule.courseName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}