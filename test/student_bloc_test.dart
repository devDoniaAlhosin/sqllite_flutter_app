import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqllite_w15_s30/bloc/student/student_bloc.dart';
import 'package:sqllite_w15_s30/bloc/student/student_event.dart';
import 'package:sqllite_w15_s30/bloc/student/student_state.dart';
import 'package:sqllite_w15_s30/controllers/student_controller.dart';
import 'package:sqllite_w15_s30/models/student.dart';
import 'package:sqllite_w15_s30/services/prefs_service.dart';
import 'package:sqllite_w15_s30/services/student_service.dart';

class FakeStudentService extends StudentService {
  FakeStudentService() : super(PrefsService());

  @override
  Future<List<Student>> getStudents({Course? course}) async {
    const all = [
      Student(id: 1, name: 'Ali Omar', age: 20, course: Course.flutter),
      Student(id: 2, name: 'Sara Ali', age: 22, course: Course.web),
      Student(id: 3, name: 'Omar Khaled', age: 21, course: Course.backend),
    ];
    if (course == null) return all;
    return all.where((s) => s.course == course).toList();
  }
}

void main() {
  blocTest<StudentBloc, StudentState>(
    'LoadStudents fills the list',
    build: () => StudentBloc(StudentController(FakeStudentService())),
    act: (bloc) => bloc.add(const LoadStudents()),
    wait: const Duration(milliseconds: 10),
    expect: () => [
      isA<StudentState>().having((s) => s.isLoading, 'loading', true),
      isA<StudentState>()
          .having((s) => s.isLoading, 'loading', false)
          .having((s) => s.students.length, 'count', 3),
    ],
  );

  blocTest<StudentBloc, StudentState>(
    'SetSearchQuery filters by name',
    build: () => StudentBloc(StudentController(FakeStudentService())),
    seed: () => const StudentState(
      students: [
        Student(id: 1, name: 'Ali Omar', age: 20, course: Course.flutter),
        Student(id: 2, name: 'Sara Ali', age: 22, course: Course.web),
        Student(id: 3, name: 'Omar Khaled', age: 21, course: Course.backend),
      ],
    ),
    act: (bloc) => bloc.add(const SetSearchQuery('ali')),
    expect: () => [
      isA<StudentState>().having(
        (s) => s.filteredStudents.map((e) => e.name).toList(),
        'filtered',
        ['Ali Omar', 'Sara Ali'],
      ),
    ],
  );
}
