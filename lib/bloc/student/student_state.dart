import 'package:equatable/equatable.dart';

import '../../models/student.dart';

/// What the screen shows right now.
///
/// [StudentBloc] emits a new [StudentState] after every event.
/// UI rebuilds with `BlocBuilder` / `context.watch<StudentBloc>()`.
class StudentState extends Equatable {
  final List<Student> students;
  final bool isLoading;
  final String? error;
  final Course? selectedCourse;
  final String searchQuery;

  const StudentState({
    this.students = const [],
    this.isLoading = false,
    this.error,
    this.selectedCourse,
    this.searchQuery = '',
  });

  /// Students after the in-memory name search is applied.
  /// (Course filter already happened in the Service.)
  List<Student> get filteredStudents {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return students;
    return students
        .where((s) => s.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  bool get hasActiveFilters =>
      selectedCourse != null || searchQuery.trim().isNotEmpty;

  StudentState copyWith({
    List<Student>? students,
    bool? isLoading,
    String? error,
    Course? selectedCourse,
    String? searchQuery,
    bool clearError = false,
    bool clearCourse = false,
  }) {
    return StudentState(
      students: students ?? this.students,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      selectedCourse:
          clearCourse ? null : (selectedCourse ?? this.selectedCourse),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [
        students,
        isLoading,
        error,
        selectedCourse,
        searchQuery,
      ];
}
