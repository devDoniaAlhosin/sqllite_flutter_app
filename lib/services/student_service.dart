import 'dart:convert';

import '../models/student.dart';
import 'prefs_service.dart';

/// CRUD for students stored in **SharedPreferences** as one JSON string.
///
/// Key layout:
/// - [studentsKey] → `[{"id":1,"name":"Ali","age":20,"course":"flutter"}, ...]`
/// - [nextIdKey] → int used like AUTOINCREMENT
///
/// Typed [Student] in/out — raw JSON never leaves this layer.
/// No Flutter widgets / Provider state here.
class StudentService {
  static const String studentsKey = 'students';
  static const String nextIdKey = 'students_next_id';

  final PrefsService _prefsService;

  StudentService(this._prefsService);

  Future<List<Student>> _readAll() async {
    final prefs = await _prefsService.prefs;
    final raw = prefs.getString(studentsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map(
          (item) => Student.fromMap(
            Map<String, Object?>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> _writeAll(List<Student> students) async {
    final prefs = await _prefsService.prefs;
    final payload = students.map((s) => s.toMap()).toList();
    await prefs.setString(studentsKey, jsonEncode(payload));
  }

  Future<int> _nextId() async {
    final prefs = await _prefsService.prefs;
    final next = (prefs.getInt(nextIdKey) ?? 1);
    await prefs.setInt(nextIdKey, next + 1);
    return next;
  }

  /// CREATE — assign a new id, append, save the whole list.
  Future<int> insertStudent(Student student) async {
    final id = await _nextId();
    final all = await _readAll();
    all.insert(0, student.copyWith(id: id));
    await _writeAll(all);
    return id;
  }

  /// READ — all students, or only one [course] when a filter is given.
  Future<List<Student>> getStudents({Course? course}) async {
    final all = await _readAll();
    final filtered = course == null
        ? all
        : all.where((s) => s.course == course).toList();
    // Newest first (highest id first if ids increase).
    filtered.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return filtered;
  }

  /// UPDATE — replace the matching id, rewrite the list.
  Future<int> updateStudent(Student student) async {
    if (student.id == null) return 0;
    final all = await _readAll();
    final index = all.indexWhere((s) => s.id == student.id);
    if (index < 0) return 0;
    all[index] = student;
    await _writeAll(all);
    return 1;
  }

  /// DELETE — remove by id, rewrite the list.
  Future<int> deleteStudent(int id) async {
    final all = await _readAll();
    final before = all.length;
    all.removeWhere((s) => s.id == id);
    if (all.length == before) return 0;
    await _writeAll(all);
    return 1;
  }
}
