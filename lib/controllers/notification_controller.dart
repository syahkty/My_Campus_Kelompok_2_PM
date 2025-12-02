import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationController {
  static final NotificationController _instance = NotificationController._internal();
  factory NotificationController() => _instance;
  NotificationController._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    final int offsetHours = DateTime.now().timeZoneOffset.inHours;

    String locationName = 'UTC'; // Default

    if (offsetHours == 7) {
      locationName = 'Asia/Jakarta';   // WIB
    } else if (offsetHours == 8) {
      locationName = 'Asia/Makassar';  // WITA
    } else if (offsetHours == 9) {
      locationName = 'Asia/Jayapura';  // WIT
    }

    try {
      tz.setLocalLocation(tz.getLocation(locationName));
      print("📍 Zona Waktu Terdeteksi (Manual): $locationName (Offset $offsetHours jam)");
    } catch (e) {
      print("⚠️ Gagal set lokasi: $e");
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    // Gunakan ikon default Flutter
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
    InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // === TAMBAHKAN BLOK INI ===
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
    flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    // 1. Minta Izin Tampil Notifikasi (Pop-up biasa)
    await androidImplementation?.requestNotificationsPermission();

    // 2. Minta Izin JADWAL ALARM (Penting untuk Schedule)
    await androidImplementation?.requestExactAlarmsPermission();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // FUNGSI 1: JADWAL
  // FUNGSI 1: JADWAL (VERSI PERBAIKAN TIMEZONE)
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {

    // 1. Logika Baru: Memaksa angka tanggal masuk ke timezone lokal
    // Ini menghindari kesalahan konversi UTC/Local
    final tz.TZDateTime finalScheduledTime = tz.TZDateTime(
      tz.local, // Pakai timezone Makassar yang sudah dideteksi
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
      scheduledDate.hour,
      scheduledDate.minute,
      scheduledDate.second,
    );

    // 2. Cek apakah waktunya sudah lewat?
    // Jika waktunya < sekarang, alarm tidak akan bunyi.
    // Kita harus pastikan dia minimal 5 detik ke depan.
    if (finalScheduledTime.isBefore(tz.TZDateTime.now(tz.local))) {
      print("⚠️ Waktu jadwal sudah terlewat! Membatalkan notifikasi.");
      return;
    }

    print("🕒 Jadwal Final (TZ): $finalScheduledTime");

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      finalScheduledTime, // Gunakan waktu yang sudah dipaksa tadi
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'channel_tugas_v3', // <--- GANTI JADI v3 (Biar fresh lagi)
          'Pengingat Tugas',
          channelDescription: 'Notifikasi deadline tugas kuliah',
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
          playSound: true,
          enableVibration: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, // Tetap gunakan ini
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
    print("✅ Notifikasi sukses dijadwalkan di channel v3");
  }

  // FUNGSI 2: INSTANT (Tes Langsung)
  Future<void> showInstantNotification(String title, String body) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'channel_tugas_v2', // <--- GANTI JADI v2 JUGA
      'Pengingat Tugas Penting',
      channelDescription: 'Notifikasi tugas',
      importance: Importance.max, // WAJIB MAX
      priority: Priority.high,    // WAJIB HIGH
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      999,
      title,
      body,
      details,
    );
    print("✅ Notifikasi Instan dikirim ke channel v2");
  }

  Future<void> scheduleWeeklyNotification({
    required int id,
    required String title,
    required String body,
    required int day,      // 1=Senin, 7=Minggu
    required int hour,     // Jam mulai
    required int minute,   // Menit mulai
  }) async {

    // 1. Tentukan Waktu Jadwal Berikutnya
    tz.TZDateTime nextInstance = _nextInstanceOfDay(day, hour, minute);

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      nextInstance,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'channel_jadwal_kuliah', // ID Channel Beda
          'Jadwal Kuliah',
          channelDescription: 'Notifikasi rutin mingguan',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, // Inexact agar aman di Infinix
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,

      // INI KUNCINYA: Ulangi setiap minggu di hari & jam yang sama
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );

    print("✅ Jadwal Kuliah di-set setiap hari ke-$day jam $hour:$minute");
  }

  // Helper: Hitung Tanggal Hari X berikutnya
  tz.TZDateTime _nextInstanceOfDay(int day, int hour, int minute) {
    tz.TZDateTime now = tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Kalau harinya beda, atau harinya sama tapi jamnya sudah lewat:
    // Maka jadwalkan untuk minggu depan.
    while (scheduledDate.weekday != day) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // Cek jika jam sudah lewat hari ini (meski harinya sama)
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }

    return scheduledDate;
  }
}