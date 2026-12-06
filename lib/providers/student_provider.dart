import 'package:flutter/foundation.dart';

import '../controllers/student_controller.dart';
import '../models/student.dart';

/// Provider — the state layer of the app.
///
/// Sits between the UI and [StudentController]:
///
///   UI -> Provider -> Controller -> Service -> PrefsService -> SharedPreferences
///
/// Responsibilities:
/// - Hold state: the student list, loading flag, error, selected filter.
/// - Call the Controller for every operation (NO business logic, NO SharedPreferences keys).
/// - Call [notifyListeners] after every state change so the UI rebuilds.
class StudentProvider extends ChangeNotifier {
  final StudentController _controller;

  StudentProvider(this._controller);

  List<Student> _students = [];
  bool _isLoading = false;
  String? _error;
  Course? _selectedCourse;
  String _searchQuery = '';

  List<Student> get students => List.unmodifiable(_students);
  bool get isLoading => _isLoading;
  String? get error => _error;
  Course? get selectedCourse => _selectedCourse;
  String get searchQuery => _searchQuery;

  /// Students after the in-memory name search is applied.
  /// (The course filter already happened in the Service (SharedPreferences read + filter).)
  List<Student> get filteredStudents {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return students;
    return _students
        .where((s) => s.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  bool get hasActiveFilters =>
      _selectedCourse != null || _searchQuery.trim().isNotEmpty;

  Future<void> loadStudents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _students = await _controller.getStudents(course: _selectedCourse);
    } catch (e) {
      _error = 'Failed to load students: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addStudent({
    required String name,
    required int age,
    required Course course,
  }) async {
    try {
      await _controller.addStudent(name: name, age: age, course: course);
      await loadStudents();
    } catch (e) {
      _error = 'Failed to add student: $e';
      notifyListeners();
    }
  }

  Future<void> updateStudent(
    Student original, {
    required String name,
    required int age,
    required Course course,
  }) async {
    try {
      await _controller.updateStudent(
        original,
        name: name,
        age: age,
        course: course,
      );
      await loadStudents();
    } catch (e) {
      _error = 'Failed to update student: $e';
      notifyListeners();
    }
  }

  Future<void> deleteStudent(int id) async {
    try {
      await _controller.deleteStudent(id);
      await loadStudents();
    } catch (e) {
      _error = 'Failed to delete student: $e';
      notifyListeners();
    }
  }

  void setCourseFilter(Course? course) {
    if (_selectedCourse == course) return;
    _selectedCourse = course;
    loadStudents();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    if (_selectedCourse != null) {
      _selectedCourse = null;
      loadStudents();
    } else {
      notifyListeners();
    }
  }
}
