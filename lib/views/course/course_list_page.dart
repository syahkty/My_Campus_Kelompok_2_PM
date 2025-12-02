import 'package:flutter/material.dart';
import 'package:manajemen_kuliah/models/course_model.dart';
import 'package:manajemen_kuliah/controllers/course_controller.dart';
import 'package:manajemen_kuliah/views/course/add_course_page.dart';

class CourseListPage extends StatelessWidget {
  const CourseListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Daftar Mata Kuliah")),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCoursePage()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<CourseModel>>(
        stream: CourseController().getCourses(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Belum ada mata kuliah"));
          }

          List<CourseModel> courses = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: courses.length,
            itemBuilder: (context, index) {
              CourseModel course = courses[index];
              Color cardColor = Color(int.parse(course.colorCode));

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                // Warna Card mengikuti tema aplikasi (Putih/Abu Gelap)
                color: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0), // Padding dalam kartu
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start, // Ratakan ke atas
                    children: [
                      // 1. AVATAR (Kiri)
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: cardColor,
                        child: Text(
                          course.courseName.isNotEmpty ? course.courseName[0].toUpperCase() : '-',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ),

                      const SizedBox(width: 15),

                      // 2. TEKS INFORMASI (Tengah - Mengisi sisa ruang)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              course.courseName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              course.lecturer,
                              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text(
                                  "${course.room} • ${course.sks} SKS",
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[600]),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),

                      // 3. TOMBOL AKSI (Kanan - Disusun Vertikal/Column)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          // Tombol Praktikum (Gelas Kimia)
                          _buildMiniButton(
                              icon: Icons.science,
                              color: Colors.orange,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AddCoursePage(course: course, isCopy: true),
                                  ),
                                );
                              }
                          ),

                          // Tombol Edit (Pensil)
                          _buildMiniButton(
                              icon: Icons.edit,
                              color: Colors.blue,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AddCoursePage(course: course),
                                  ),
                                );
                              }
                          ),

                          // Tombol Hapus (Sampah)
                          _buildMiniButton(
                              icon: Icons.delete,
                              color: Colors.red,
                              onTap: () {
                                CourseController().deleteCourse(course.id);
                              }
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // Widget Kecil untuk Tombol agar rapi vertikal
  Widget _buildMiniButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8), // Jarak antar tombol
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1), // Background transparan
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 18), // Icon lebih kecil
      ),
    );
  }
}