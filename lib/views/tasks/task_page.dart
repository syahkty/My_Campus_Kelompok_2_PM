import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:manajemen_kuliah/models/task_model.dart';
import 'package:manajemen_kuliah/controllers/task_controller.dart';
import 'package:manajemen_kuliah/views/tasks/add_task_page.dart';
import 'package:manajemen_kuliah/views/tasks/task_detail_page.dart';

class TaskPage extends StatelessWidget {
  const TaskPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Daftar Tugas"),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Belum Selesai"),
              Tab(text: "Riwayat Selesai"),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Colors.green,
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTaskPage()));
          },
          child: const Icon(Icons.add, color: Colors.white),
        ),
        body: const TabBarView(
          children: [
            TaskList(isCompleted: false), // Tab 1
            TaskList(isCompleted: true),  // Tab 2
          ],
        ),
      ),
    );
  }
}

class TaskList extends StatelessWidget {
  final bool isCompleted;
  const TaskList({super.key, required this.isCompleted});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TaskModel>>(
      stream: TaskController().getTasks(isCompleted: isCompleted),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                    isCompleted ? Icons.task_alt : Icons.assignment_turned_in,
                    size: 80,
                    color: Colors.grey[300]
                ),
                Text(
                    isCompleted ? "Belum ada tugas selesai" : "Hore! Tidak ada tugas",
                    style: TextStyle(color: Colors.grey[500])
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final task = snapshot.data![index];
            final isOverdue = task.deadline.isBefore(DateTime.now()) && !task.isCompleted;

            // Ambil maksimal 2 sub-tugas untuk preview
            final previewSubtasks = task.subtasks.take(2).toList();
            final remainingCount = task.subtasks.length - 2;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              // Warna Card mengikuti tema (Putih/Abu Gelap)
              color: Theme.of(context).cardColor,
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailPage(task: task),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. CHECKBOX (Kiri)
                      Transform.scale(
                        scale: 1.2,
                        child: Checkbox(
                          value: task.isCompleted,
                          activeColor: Colors.green,
                          shape: const CircleBorder(),
                          onChanged: (val) {
                            TaskController().toggleTaskStatus(task.id, task.isCompleted);
                          },
                        ),
                      ),

                      // 2. KONTEN TENGAH
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // A. Judul Tugas (FIX DARK MODE)
                            Text(
                              task.title,
                              style: TextStyle(
                                decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                // === PERBAIKAN DI SINI ===
                                // Jika selesai: Grey.
                                // Jika belum: Ikuti Tema (Hitam/Putih otomatis)
                                color: task.isCompleted
                                    ? Colors.grey
                                    : Theme.of(context).textTheme.bodyLarge?.color,
                                // =========================
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),

                            // B. Nama Matkul & Tanggal
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                // Chip Nama Matkul
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    task.courseName,
                                    style: const TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Tanggal
                                Icon(Icons.calendar_today, size: 12, color: isOverdue ? Colors.red : Colors.grey),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('d MMM').format(task.deadline),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isOverdue ? Colors.red : Colors.grey,
                                    fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // C. PROGRESS BAR
                            if (!task.isCompleted) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: LinearProgressIndicator(
                                        value: task.progress / 100,
                                        backgroundColor: Colors.grey.withOpacity(0.2), // Transparan biar aman di dark mode
                                        color: _getProgressColor(task.progress),
                                        minHeight: 6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "${task.progress.toInt()}%",
                                    style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],

                            // D. PREVIEW SUB-TASKS
                            if (previewSubtasks.isNotEmpty && !task.isCompleted) ...[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: previewSubtasks.map((sub) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Row(
                                      children: [
                                        Icon(
                                          sub.isDone ? Icons.check_circle : Icons.circle_outlined,
                                          size: 12,
                                          color: sub.isDone ? Colors.green : Colors.grey,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            sub.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600], // Grey aman di kedua mode
                                              decoration: sub.isDone ? TextDecoration.lineThrough : null,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (remainingCount > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2, left: 18),
                                  child: Text(
                                    "+ $remainingCount sub-tugas lainnya...",
                                    style: const TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),

                      // 3. TOMBOL HAPUS (Kanan)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.grey),
                        onPressed: () {
                          TaskController().deleteTask(task.id);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _getProgressColor(double progress) {
    if (progress < 30) return Colors.red;
    if (progress < 70) return Colors.orange;
    return Colors.green;
  }
}