import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:manajemen_kuliah/controllers/auth_controller.dart';
import 'package:manajemen_kuliah/controllers/notification_controller.dart';
import 'package:manajemen_kuliah/views/auth/login_page.dart';
import '../../controllers/theme_controller.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // User harus diambil di dalam build atau dengan listener agar reaktif
  User? get user => FirebaseAuth.instance.currentUser;
  bool _isNotifEnabled = true;
  bool _isUploading = false; // Status loading upload

  // --- FUNGSI HANDLER EDIT FOTO ---
  // FUNGSI UNTUK MENAMPILKAN POPUP KRITIK & SARAN
  void _showFeedbackDialog(BuildContext context) {
    final TextEditingController feedbackController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder( // Gunakan StatefulBuilder agar bisa update loading state di dalam dialog
            builder: (context, setStateDialog) {
              return AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.rate_review, color: Colors.blue),
                    SizedBox(width: 10),
                    Text("Kritik & Saran"),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Punya masukan untuk aplikasi Manajemen Kuliah ini? Beritahu kami!",
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: feedbackController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: "Tulis saran atau laporan bug di sini...",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: isSubmitting ? null : () => Navigator.pop(context),
                    child: const Text("Batal", style: TextStyle(color: Colors.grey)),
                  ),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                      if (feedbackController.text.trim().isEmpty) return;

                      setStateDialog(() => isSubmitting = true);

                      try {
                        // URL API Next.js kamu.
                        // CATATAN PENTING:
                        // Jika pakai Android Emulator, gunakan '10.0.2.2' sebagai pengganti 'localhost'.
                        // Jika pakai HP fisik, ganti dengan IP Address WiFi laptopmu (misal: 192.168.1.5).
                        final url = Uri.parse('https://feedback.syahkty.dev/api/feedback');

                        final response = await http.post(
                          url,
                          headers: {'Content-Type': 'application/json',
                            'Authorization': 'Bearer ${dotenv.env['API_SECRET_TOKEN']}',},
                          body: jsonEncode({
                            'projectId': 'app_manajemen_kuliah',
                            'projectName': 'Aplikasi Manajemen Kuliah',
                            'platform': 'Mobile/Flutter',
                            'userId': user?.uid ?? 'anonim',
                            'userName': user?.displayName ?? 'Tanpa Nama',
                            'userEmail': user?.email ?? 'Tanpa Email',
                            'pesan': feedbackController.text.trim(),
                          }),
                        ).timeout(const Duration(seconds: 10));

                        if (context.mounted) {
                          if (response.statusCode == 201) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Terima kasih atas saran Anda!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } else {
                            throw Exception('Gagal dari server: ${response.statusCode}');
                          }
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal mengirim saran: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } finally {
                        if (context.mounted) {
                          setStateDialog(() => isSubmitting = false);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Text("Kirim", style: TextStyle(color: Colors.white)),
                  ),
                ],
              );
            }
        );
      },
    );
  }

  Future<void> _handleEditPhoto() async {
    setState(() => _isUploading = true); // Mulai loading

    try {
      String? newUrl = await AuthController().updateProfilePicture();

      if (newUrl != null) {
        // Jika berhasil, user di-reload agar UI terupdate
        await user?.reload();
        setState(() {}); // Trigger rebuild UI

        if(mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto profil berhasil diperbarui!'), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal upload foto: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if(mounted) setState(() => _isUploading = false); // Selesai loading
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pengaturan"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // 1. KARTU PROFIL BESAR DENGAN TOMBOL EDIT
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Column(
                children: [
                  // --- BAGIAN FOTO DAN TOMBOL EDIT ---
                  Stack(
                    children: [
                      // Foto Profil
                      CircleAvatar(
                        radius: 50, // Diperbesar sedikit
                        backgroundColor: Colors.grey[300],
                        backgroundImage: user?.photoURL != null
                            ? NetworkImage(user!.photoURL!)
                            : null,
                        child: user?.photoURL == null
                            ? const Icon(Icons.person, size: 50, color: Colors.grey)
                            : null,
                      ),

                      // Indikator Loading
                      if (_isUploading)
                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black45,
                            ),
                            child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                          ),
                        ),

                      // Tombol Edit (Ikon Pensil)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: InkWell(
                          onTap: _isUploading ? null : _handleEditPhoto, // Disable jika sedang upload
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(color: cardColor, width: 3), // Border putih/gelap
                            ),
                            child: const Icon(Icons.edit, color: Colors.white, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Text(
                    user?.displayName ?? "Mahasiswa",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  Text(
                    user?.email ?? "email@contoh.com",
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 2. LIST PENGATURAN (Sama seperti sebelumnya)
            _buildSectionTitle("Umum"),

            _buildSettingsTile(
              icon: Icons.notifications_active,
              title: "Notifikasi Jadwal",
              trailing: Switch(
                value: _isNotifEnabled,
                activeColor: Colors.blue,
                onChanged: (val) {
                  setState(() => _isNotifEnabled = val);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Notifikasi ${val ? 'Aktif' : 'Non-aktif'} (Simulasi)")),
                  );
                },
              ),
            ),

            _buildSettingsTile(
              icon: Icons.dark_mode,
              title: "Tema Aplikasi",
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _getThemeText(ThemeController().themeNotifier.value),
                    style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 5),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
              onTap: () => _showThemeDialog(context),
            ),

            const SizedBox(height: 20),
            _buildSectionTitle("Tentang"),

            _buildSettingsTile(
              icon: Icons.info,
              title: "Versi Aplikasi",
              trailing: Text("1.0.0", style: TextStyle(color: Colors.grey[600])),
            ),

            _buildSettingsTile(
              icon: Icons.groups, // Ganti icon jadi Group
              title: "Tim Pengembang",
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Kelompok 2", style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(width: 3),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
              onTap: () => _showTeamDialog(context), // Buka Popup
            ),

            _buildSettingsTile(
              icon: Icons.feedback,
              title: "Kritik dan Saran",
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              onTap: () => _showFeedbackDialog(context),
            ),

            const SizedBox(height: 40),

            _buildSectionTitle("Area Demo"),
            _buildSettingsTile(
              icon: Icons.touch_app,
              title: "Simulasi Notifikasi",
              trailing: const Icon(Icons.play_circle_fill, color: Colors.green),
              onTap: () {
                // Panggil Notifikasi Detik Itu Juga
                NotificationController().showInstantNotification(
                    "Pengingat Tugas ⏰",
                    "Halo! Ini contoh tampilan notifikasi untuk tugas 'Pemrograman Mobile'. Segera kumpulkan ya!"
                );

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Notifikasi dikirim! Cek bar atas.")),
                );
              },
            ),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  _showLogoutDialog(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.withOpacity(0.1),
                  foregroundColor: Colors.red,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                icon: const Icon(Icons.logout),
                label: const Text("Keluar Akun"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FUNGSI BARU: MENAMPILKAN POPUP ANGGOTA KELOMPOK
  void _showTeamDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Column(
            children: [
              Icon(Icons.code, size: 40, color: Colors.blue),
              SizedBox(height: 10),
              Text("Kelompok 2", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("Pemrograman Mobile", style: TextStyle(fontSize: 14, color: Colors.grey)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMemberInfo("Reihan Abta Afghani", "F52123034", "Project Manager"),
                const Divider(),
                _buildMemberInfo("Andi Syahkty Alifah Assalam", "F52123043", "Programmer MVC"),
                const Divider(),
                _buildMemberInfo("Dian Wulandari", "F52123060", "Firebase Specialist"),
                const Divider(),
                _buildMemberInfo("Annisa Diandra Wahani", "F52123053", "Testing / QA"),
                const Divider(),
                _buildMemberInfo("Muthia Rizka Y Inga", "F52123036", "UI/UX Designer"),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Tutup"),
            ),
          ],
        );
      },
    );
  }



  // WIDGET HELPER UNTUK BARIS NAMA
  Widget _buildMemberInfo(String name, String nim, String role) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(nim, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  role,
                  style: const TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // DIALOG LOGOUT (Sama seperti sebelumnya)
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Yakin ingin keluar akun?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await AuthController().signOut();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                );
              }
            },
            child: const Text("Ya, Keluar", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // WIDGET HELPER (Sama seperti sebelumnya)
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 5),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.blue, size: 20),
        ),
        title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w500)
        ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  String _getThemeText(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light: return "Terang";
      case ThemeMode.dark: return "Gelap";
      default: return "Ikuti Sistem";
    }
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Pilih Tema"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRadioOption("Ikuti Sistem", ThemeMode.system),
              _buildRadioOption("Mode Terang", ThemeMode.light),
              _buildRadioOption("Mode Gelap", ThemeMode.dark),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRadioOption(String title, ThemeMode mode) {
    return RadioListTile<ThemeMode>(
      title: Text(title),
      value: mode,
      groupValue: ThemeController().themeNotifier.value,
      onChanged: (val) {
        if (val != null) {
          ThemeController().changeTheme(val);
          Navigator.pop(context);
          setState(() {});
        }
      },
    );
  }
}