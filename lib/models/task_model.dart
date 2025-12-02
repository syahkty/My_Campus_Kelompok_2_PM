import 'package:cloud_firestore/cloud_firestore.dart';

// Class kecil untuk Sub-tugas
class Subtask {
  String title;
  bool isDone;

  Subtask({required this.title, this.isDone = false});

  Map<String, dynamic> toMap() => {'title': title, 'is_done': isDone};

  factory Subtask.fromMap(Map<String, dynamic> map) {
    return Subtask(
      title: map['title'] ?? '',
      isDone: map['is_done'] ?? false,
    );
  }
}

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String courseId;
  final String courseName;
  final DateTime deadline;
  final bool isCompleted;
  // FIELD BARU
  final double progress; // 0.0 sampai 100.0
  final List<Subtask> subtasks;

  TaskModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.courseId,
    required this.courseName,
    required this.deadline,
    this.isCompleted = false,
    this.progress = 0.0,
    this.subtasks = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'course_id': courseId,
      'course_name': courseName,
      'deadline': Timestamp.fromDate(deadline),
      'is_completed': isCompleted,
      'progress': progress,
      'subtasks': subtasks.map((s) => s.toMap()).toList(),
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map, String id) {
    return TaskModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      courseId: map['course_id'] ?? '',
      courseName: map['course_name'] ?? '',
      deadline: (map['deadline'] as Timestamp).toDate(),
      isCompleted: map['is_completed'] ?? false,
      progress: (map['progress'] ?? 0).toDouble(),
      subtasks: List<Subtask>.from(
        (map['subtasks'] ?? []).map((x) => Subtask.fromMap(x)),
      ),
    );
  }
}