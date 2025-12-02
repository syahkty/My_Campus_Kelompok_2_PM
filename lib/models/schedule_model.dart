class ScheduleModel {
  final String id;
  final String courseId;    // Link ke ID Mata Kuliah
  final String courseName;  // Kita simpan namanya juga biar gampang ditampilkan
  final String room;        // Ruangan bisa beda dengan default matkul
  final int day;            // 1=Senin, 2=Selasa, dst
  final String startTime;   // Format "08:00"
  final String endTime;     // Format "10:00"
  final String colorCode;   // Warna ngikut mata kuliah

  ScheduleModel({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.room,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.colorCode,
  });

  Map<String, dynamic> toMap() {
    return {
      'course_id': courseId,
      'course_name': courseName,
      'room': room,
      'day': day,
      'start_time': startTime,
      'end_time': endTime,
      'color_code': colorCode,
    };
  }

  factory ScheduleModel.fromMap(Map<String, dynamic> map, String id) {
    return ScheduleModel(
      id: id,
      courseId: map['course_id'] ?? '',
      courseName: map['course_name'] ?? '',
      room: map['room'] ?? '',
      day: map['day'] ?? 1,
      startTime: map['start_time'] ?? '00:00',
      endTime: map['end_time'] ?? '00:00',
      colorCode: map['color_code'] ?? '0xFF000000',
    );
  }
}