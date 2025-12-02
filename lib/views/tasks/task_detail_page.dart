import 'package:flutter/material.dart';
import 'package:manajemen_kuliah/models/task_model.dart';
import 'package:manajemen_kuliah/controllers/task_controller.dart';

import 'package:firebase_auth/firebase_auth.dart';

class TaskDetailPage extends StatefulWidget {
  final TaskModel task;
  const TaskDetailPage({super.key, required this.task});

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late String _currentTitle;
  late String _currentDescription;
  late double _currentProgress;
  late List<Subtask> _currentSubtasks;

  final TextEditingController _subtaskController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentTitle = widget.task.title;
    _currentDescription = widget.task.description;
    _currentProgress = widget.task.progress;
    _currentSubtasks = List.from(widget.task.subtasks);
  }

  void _updateProgressDatabase() {
    TaskController().updateTaskData(widget.task.id, _currentProgress, _currentSubtasks);
  }

  void _showShareDialog() {
    final emailCtrl = TextEditingController();
    bool isSending = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder( // Pakai StatefulBuilder biar bisa loading di dialog
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text("Bagikan Tugas"),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Masukkan Email teman yang sudah terdaftar di aplikasi ini:"),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(
                        labelText: "Email Teman",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email),
                      ),
                    ),
                    if (isSending) const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: CircularProgressIndicator(),
                    )
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
                  ElevatedButton(
                    onPressed: isSending ? null : () async {
                      if (emailCtrl.text.isEmpty) return;

                      setDialogState(() => isSending = true); // Loading on

                      // 1. Cari UID Teman
                      // Di dalam tombol kirim:
                      String? friendUid = await TaskController().findUserUidByEmail(emailCtrl.text.trim().toLowerCase());

                      if (friendUid == null) {
                        setDialogState(() => isSending = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Email teman tidak ditemukan!")),
                          );
                        }
                        return;
                      }

                      // 2. Kirim Tugas
                      // Ambil nama pengirim (User sekarang)
                      String myName = FirebaseAuth.instance.currentUser?.displayName ?? "Temanmu";

                      // Kita harus reconstruct TaskModel lengkap (karena di detail mungkin ada perubahan lokal)
                      TaskModel taskToSend = TaskModel(
                        id: widget.task.id,
                        title: _currentTitle,
                        description: _currentDescription,
                        courseId: widget.task.courseId,
                        courseName: widget.task.courseName,
                        deadline: widget.task.deadline,
                        subtasks: _currentSubtasks,
                      );

                      await TaskController().shareTaskToFriend(
                          friendUid: friendUid,
                          senderName: myName,
                          task: taskToSend
                      );

                      if (mounted) {
                        Navigator.pop(context); // Tutup dialog
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Berhasil dikirim ke inbox teman!")),
                        );
                      }
                    },
                    child: const Text("Kirim"),
                  ),
                ],
              );
            }
        );
      },
    );
  }

  void _showEditDialog() {
    final titleCtrl = TextEditingController(text: _currentTitle);
    final descCtrl = TextEditingController(text: _currentDescription);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Info Tugas"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: "Judul Tugas"),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Deskripsi"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () async {
              await TaskController().updateTaskText(
                  widget.task.id,
                  titleCtrl.text,
                  descCtrl.text
              );

              setState(() {
                _currentTitle = titleCtrl.text;
                _currentDescription = descCtrl.text;
              });

              if (mounted) Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Info tugas berhasil diupdate!")),
              );
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Detail Tugas"),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: "Edit Judul & Deskripsi",
            onPressed: _showEditDialog,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: "Bagikan ke Teman",
            onPressed: _showShareDialog, // Kita buat fungsi ini di bawah
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. JUDUL & INFO MATKUL
            Text(
              _currentTitle,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Chip(
              label: Text(widget.task.courseName),
              backgroundColor: Colors.blue.withOpacity(0.1),
              labelStyle: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // 2. DESKRIPSI LENGKAP (PERBAIKAN DARK MODE)
            const Text("Deskripsi:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                // Gunakan CardColor (Otomatis Putih/Abu Gelap sesuai tema)
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.withOpacity(0.3)), // Border transparan
              ),
              child: Text(
                _currentDescription.isEmpty ? "Tidak ada deskripsi" : _currentDescription,
                style: const TextStyle(fontSize: 16), // Warna teks otomatis ikut tema
              ),
            ),
            const SizedBox(height: 30),

            // 3. SLIDER PROGRESS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Progres Pengerjaan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text("${_currentProgress.toInt()}%", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
              ],
            ),
            Slider(
              value: _currentProgress,
              min: 0,
              max: 100,
              divisions: 20,
              label: "${_currentProgress.toInt()}%",
              onChanged: (val) {
                setState(() => _currentProgress = val);
                _updateProgressDatabase();
              },
            ),

            const SizedBox(height: 30),

            // 4. SUB-TASKS (PERBAIKAN WARNA TEKS)
            const Text("Sub-Tugas / Todo List", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _currentSubtasks.length,
              itemBuilder: (context, index) {
                final sub = _currentSubtasks[index];
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero, // Biar rapi rata kiri
                  title: Text(
                    sub.title,
                    style: TextStyle(
                      decoration: sub.isDone ? TextDecoration.lineThrough : null,
                      // Jika selesai: Grey. Jika belum: Ikuti warna teks Tema.
                      color: sub.isDone
                          ? Colors.grey
                          : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  value: sub.isDone,
                  activeColor: Colors.blue,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (val) {
                    setState(() {
                      sub.isDone = val!;
                    });
                    _updateProgressDatabase();
                  },
                  secondary: IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _currentSubtasks.removeAt(index);
                      });
                      _updateProgressDatabase();
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 10),

            // Input Tambah Subtugas
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subtaskController,
                    decoration: InputDecoration(
                      hintText: "Tambah sub-tugas baru...",
                      filled: true,
                      fillColor: Theme.of(context).cardColor, // Warna input box ikut tema
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.green, size: 40),
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    if (_subtaskController.text.isNotEmpty) {
                      setState(() {
                        _currentSubtasks.add(
                            Subtask(title: _subtaskController.text)
                        );
                        _subtaskController.clear();
                      });
                      _updateProgressDatabase();
                    }
                  },
                )
              ],
            ),
            // Tambahan padding bawah agar tidak mentok
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}