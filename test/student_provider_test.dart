import 'package:flutter_test/flutter_test.dart';
import 'package:sqllite_w15_s30/controllers/student_controller.dart';
import 'package:sqllite_w15_s30/models/student.dart';
import 'package:sqllite_w15_s30/providers/student_provider.dart';
import 'package:sqllite_w15_s30/services/database_service.dart';
import 'package:sqllite_w15_s30/services/student_service.dart';

class FakeStudentService extends StudentService {
  FakeStudentService() : super(DatabaseService());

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
  test('Provider search filters loaded students by name', () async {
    final provider = StudentProvider(StudentController(FakeStudentService()));
    await provider.loadStudents();

    expect(provider.students.length, 3);
    expect(provider.filteredStudents.length, 3);

    provider.setSearchQuery('ali');
    expect(provider.filteredStudents.map((s) => s.name), [
      'Ali Omar',
      'Sara Ali',
    ]);
    expect(provider.hasActiveFilters, isTrue);

    provider.clearFilters();
    expect(provider.filteredStudents.length, 3);
  });
}
