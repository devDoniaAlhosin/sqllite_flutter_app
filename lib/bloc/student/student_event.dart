import 'package:equatable/equatable.dart';

import '../../models/student.dart';

/// Events the UI sends to [StudentBloc].
///
/// UI never calls the Controller/Service directly — it only does:
/// `context.read<StudentBloc>().add(SomeEvent(...))`
sealed class StudentEvent extends Equatable {
  const StudentEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) students from SharedPreferences.
class LoadStudents extends StudentEvent {
  const LoadStudents();
}

class AddStudent extends StudentEvent {
  final String name;
  final int age;
  final Course course;

  const AddStudent({
    required this.name,
    required this.age,
    required this.course,
  });

  @override
  List<Object?> get props => [name, age, course];
}

class UpdateStudent extends StudentEvent {
  final Student original;
  final String name;
  final int age;
  final Course course;

  const UpdateStudent({
    required this.original,
    required this.name,
    required this.age,
    required this.course,
  });

  @override
  List<Object?> get props => [original, name, age, course];
}

class DeleteStudent extends StudentEvent {
  final int id;

  const DeleteStudent(this.id);

  @override
  List<Object?> get props => [id];
}

class SetCourseFilter extends StudentEvent {
  final Course? course;

  const SetCourseFilter(this.course);

  @override
  List<Object?> get props => [course];
}

class SetSearchQuery extends StudentEvent {
  final String query;

  const SetSearchQuery(this.query);

  @override
  List<Object?> get props => [query];
}

class ClearFilters extends StudentEvent {
  const ClearFilters();
}
