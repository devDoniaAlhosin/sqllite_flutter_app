import 'package:flutter_bloc/flutter_bloc.dart';

import '../../controllers/student_controller.dart';
import 'student_event.dart';
import 'student_state.dart';

/// BLoC — the state layer (same job as the old Provider).
///
///   UI -> BLoC -> Controller -> Service -> PrefsService -> SharedPreferences
///
/// Responsibilities:
/// - Hold state via [StudentState]
/// - Handle [StudentEvent]s from the UI
/// - Call the Controller (NO SharedPreferences keys here)
/// - [emit] a new state so the UI rebuilds
class StudentBloc extends Bloc<StudentEvent, StudentState> {
  final StudentController _controller;

  StudentBloc(this._controller) : super(const StudentState()) {
    on<LoadStudents>(_onLoadStudents);
    on<AddStudent>(_onAddStudent);
    on<UpdateStudent>(_onUpdateStudent);
    on<DeleteStudent>(_onDeleteStudent);
    on<SetCourseFilter>(_onSetCourseFilter);
    on<SetSearchQuery>(_onSetSearchQuery);
    on<ClearFilters>(_onClearFilters);
  }

  Future<void> _onLoadStudents(
    LoadStudents event,
    Emitter<StudentState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final students =
          await _controller.getStudents(course: state.selectedCourse);
      emit(state.copyWith(students: students, isLoading: false));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          error: 'Failed to load students: $e',
        ),
      );
    }
  }

  Future<void> _onAddStudent(
    AddStudent event,
    Emitter<StudentState> emit,
  ) async {
    try {
      await _controller.addStudent(
        name: event.name,
        age: event.age,
        course: event.course,
      );
      add(const LoadStudents());
    } catch (e) {
      emit(state.copyWith(error: 'Failed to add student: $e'));
    }
  }

  Future<void> _onUpdateStudent(
    UpdateStudent event,
    Emitter<StudentState> emit,
  ) async {
    try {
      await _controller.updateStudent(
        event.original,
        name: event.name,
        age: event.age,
        course: event.course,
      );
      add(const LoadStudents());
    } catch (e) {
      emit(state.copyWith(error: 'Failed to update student: $e'));
    }
  }

  Future<void> _onDeleteStudent(
    DeleteStudent event,
    Emitter<StudentState> emit,
  ) async {
    try {
      await _controller.deleteStudent(event.id);
      add(const LoadStudents());
    } catch (e) {
      emit(state.copyWith(error: 'Failed to delete student: $e'));
    }
  }

  Future<void> _onSetCourseFilter(
    SetCourseFilter event,
    Emitter<StudentState> emit,
  ) async {
    if (state.selectedCourse == event.course) return;
    emit(
      state.copyWith(
        selectedCourse: event.course,
        clearCourse: event.course == null,
      ),
    );
    add(const LoadStudents());
  }

  void _onSetSearchQuery(
    SetSearchQuery event,
    Emitter<StudentState> emit,
  ) {
    if (state.searchQuery == event.query) return;
    emit(state.copyWith(searchQuery: event.query));
  }

  Future<void> _onClearFilters(
    ClearFilters event,
    Emitter<StudentState> emit,
  ) async {
    final hadCourse = state.selectedCourse != null;
    emit(state.copyWith(searchQuery: '', clearCourse: true));
    if (hadCourse) {
      add(const LoadStudents());
    }
  }
}
