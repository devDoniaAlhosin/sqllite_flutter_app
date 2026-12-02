import '../models/student.dart';
import '../services/student_service.dart';

/// Controller — the business-logic layer of the app.
///
/// Sits between [StudentProvider] and [StudentService]:
///
///   UI -> Provider -> Controller -> Service -> DatabaseService -> SQLite
///
/// Responsibilities:
/// - Validate input (name not empty, age 1-120) before anything is saved.
/// - Build / edit [Student] objects (trim name, keep `id` on update).
/// - Decide which [StudentService] CRUD call to make.
///
/// It is a plain Dart class: NO `ChangeNotifier`, NO `notifyListeners()`,
/// NO Flutter widgets, NO SQL. State/notification is the Provider's job,
/// SQL is the Service's job.
class StudentController {
  final StudentService _service;

  StudentController(this._service);

  /// READ — all students, or only one [course] when a filter is given.
  Future<List<Student>> getStudents({Course? course}) {
    return _service.getStudents(course: course);
  }

  /// CREATE — validate input, build the [Student], then insert it.
  /// Returns the new row id assigned by SQLite.
  Future<int> addStudent({
    required String name,
    required int age,
    required Course course,
  }) {
    final student = Student(
      name: _validateName(name),
      age: _validateAge(age),
      course: course,
    );
    return _service.insertStudent(student);
  }

  /// UPDATE — build the edited copy (same `id`, new values), then save it.
  Future<int> updateStudent(
    Student original, {
    required String name,
    required int age,
    required Course course,
  }) {
    if (original.id == null) {
      throw ArgumentError('Cannot update a student without an id');
    }
    final updated = original.copyWith(
      name: _validateName(name),
      age: _validateAge(age),
      course: course,
    );
    return _service.updateStudent(updated);
  }

  /// DELETE — remove one student by id.
  Future<int> deleteStudent(int id) {
    return _service.deleteStudent(id);
  }

  String _validateName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Name cannot be empty');
    }
    return trimmed;
  }

  int _validateAge(int age) {
    if (age < 1 || age > 120) {
      throw ArgumentError('Age must be between 1 and 120');
    }
    return age;
  }
}
