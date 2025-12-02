import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class AuthController {
  // Instance dari Firebase
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Fungsi untuk mendapatkan User saat ini (cek login/belum)
  User? get currentUser => _auth.currentUser;

  // Fungsi Utama: Sign In with Google
  Future<User?> signInWithGoogle() async {
    try {
      // 1. PROSES LOGIN GOOGLE (Paling Vital)
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // User batal tekan tombol

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await _auth.signInWithCredential(credential);
      User? user = userCredential.user;

      // 2. PROSES DATABASE (Tambahan)
      // Kita pisahkan error handling-nya agar tidak mengganggu login utama
      if (user != null) {
        try {
          await _saveUserToFirestore(user);
        } catch (dbError) {
          // Jika database error, biarkan saja (jangan return null)
          // Cukup print errornya biar kita tahu kenapa
          print("⚠️ Login Berhasil, tapi Gagal Simpan Database: $dbError");
        }
      }

      // 3. KEMBALIKAN USER (Login Sukses)
      return user;

    } catch (e) {
      // Ini hanya kepanggil jika PROSES NOMOR 1 (Login Google) yang error
      print("❌ Error Fatal Login Google: $e");
      return null;
    }
  }

  // Fungsi Logika Simpan User ke Database
  Future<void> _saveUserToFirestore(User user) async {
    // Cek dulu apakah user ini sudah pernah login sebelumnya?
    DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();

    // Jika belum ada (Pengguna Baru), maka buat dokumen baru
    if (!doc.exists) {
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'display_name': user.displayName,
        'photo_url': user.photoURL,
        'created_at': FieldValue.serverTimestamp(),
        'role': 'student', // Default role
      });
    }
  }

  // Fungsi Logout
  Future<void> signOut() async {
    await _googleSignIn.signOut(); // Logout dari Google
    await _auth.signOut();         // Logout dari Firebase
  }

  Future<String?> updateProfilePicture() async {
    try {
      // 1. Buka Galeri HP dan pilih gambar
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

      if (image == null) return null; // User batal memilih

      // 2. Siapkan path file
      File file = File(image.path);
      String userId = _auth.currentUser!.uid;

      // 3. Buat referensi lokasi penyimpanan di Firebase Storage
      // Foto akan disimpan di folder: users/{USER_ID}/profile.jpg
      Reference ref = _storage.ref().child('users/$userId/profile.jpg');

      // 4. Mulai proses Upload
      UploadTask uploadTask = ref.putFile(file);

      // Tunggu hingga upload selesai
      TaskSnapshot snapshot = await uploadTask;

      // 5. Ambil URL download dari file yang baru diupload
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // 6. Update data user di Firebase Auth dengan URL foto baru
      await _auth.currentUser!.updatePhotoURL(downloadUrl);
      await _auth.currentUser!.reload(); // Reload agar data di aplikasi terupdate

      return downloadUrl; // Berhasil, kembalikan URL baru
    } catch (e) {
      print("Error uploading profile picture: $e");
      throw e; // Lempar error agar bisa ditangkap di View
    }
  }
}