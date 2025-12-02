class CourseModel {
  final String id;
  final String courseName;
  final String lecturer;
  final String room;
  final int sks;
  final String colorCode;

  CourseModel({
    required this.id,
    required this.courseName,
    required this.lecturer,
    required this.room,
    required this.sks,
    required this.colorCode,
  });

  factory CourseModel.fromMap(Map<String, dynamic> map, String documentId) {
    return CourseModel(
      id: documentId,
      courseName: map['course_name'] ?? '',
      lecturer: map['lecturer'] ?? '',
      room: map['room'] ?? '',
      sks: map['sks'] ?? 2,
      colorCode: map['color_code'] ?? '0xFF2196F3',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'course_name': courseName,
      'lecturer': lecturer,
      'room': room,
      'sks': sks,
      'color_code': colorCode,
    };
  }

  // ==========================================
  // TAMBAHKAN KODE DI BAWAH INI (PENTING!)
  // ==========================================

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is CourseModel &&
        other.id == id; // Kuncinya di sini: Bandingkan ID-nya
  }

  @override
  int get hashCode => id.hashCode;
}