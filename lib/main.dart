import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

// Import Service & View
import 'package:manajemen_kuliah/controllers/notification_controller.dart';
import 'package:manajemen_kuliah/controllers/theme_controller.dart';
import 'package:manajemen_kuliah/views/auth/login_page.dart';
import 'package:manajemen_kuliah/views/dashboard/home_page.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  // 1. Pastikan Binding siap
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Load file .env (WAJIB pakai await)
  await dotenv.load(fileName: ".env");

  // 3. Inisialisasi Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 4. Inisialisasi Format Tanggal (Indonesia)
  await initializeDateFormatting('id_ID', null);

  // 5. Inisialisasi Notifikasi
  await NotificationController().init();

  // 6. Load Tema yang tersimpan
  await ThemeController().loadTheme();

  // 7. Jalankan Aplikasi
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController().themeNotifier,
      builder: (context, currentMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'My Campus', // Nama Aplikasi di Recent Apps

          // --- TEMA TERANG ---
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.grey[100],
            cardColor: Colors.white,
            colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.blue,
                brightness: Brightness.light
            ),
            useMaterial3: true,
            textTheme: GoogleFonts.poppinsTextTheme(),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              elevation: 0,
            ),
          ),

          // --- TEMA GELAP ---
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
              surface: const Color(0xFF1E1E1E),
            ),
            useMaterial3: true,
            textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1E1E1E),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            iconTheme: const IconThemeData(color: Colors.white70),
          ),

          // Ikuti Mode yang dipilih user
          themeMode: currentMode,

          // Logika Login: Cek apakah user sudah login?
          home: StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, snapshot) {
              // Jika sedang loading cek status login
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                    body: Center(child: CircularProgressIndicator())
                );
              }

              // Jika User Ada (Sudah Login) -> Masuk Dashboard
              if (snapshot.hasData) {
                return const HomePage();
              }

              // Jika Belum Login -> Masuk Login Page
              return const LoginPage();
            },
          ),
        );
      },
    );
  }
}