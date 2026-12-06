import 'package:flutter_test/flutter_test.dart';
import 'package:sqllite_w15_s30/controllers/student_controller.dart';
import 'package:sqllite_w15_s30/models/student.dart';
import 'package:sqllite_w15_s30/services/prefs_service.dart';
import 'package:sqllite_w15_s30/services/student_service.dart';

/// In-memory fake: records what the Controller asked the Service to save,
/// without touching SharedPreferences.
class FakeStudentService extends StudentService {
  FakeStudentService() : super(PrefsService());

  Student? inserted;
  Student? updated;

  @override
  Future<int> insertStudent(Student student) async {
    inserted = student;
    return 1;
  }

  @override
  Future<int> updateStudent(Student student) async {
    updated = student;
    return 1;
  }
}

void main() {
  test('Controller trims name and builds Student on add', () async {
    final service = FakeStudentService();
    final controller = StudentController(service);

    final id = await controller.addStudent(
      name: '  Ali  ',
      age: 20,
      course: Course.web,
    );

    expect(id, 1);
    expect(service.inserted?.name, 'Ali');
    expect(service.inserted?.age, 20);
    expect(service.inserted?.course, Course.web);
    expect(service.inserted?.id, isNull);
  });

  test('Controller rejects empty name and invalid age', () async {
    final controller = StudentController(FakeStudentService());

    expect(
      () => controller.addStudent(name: ' ', age: 20, course: Course.web),
      throwsArgumentError,
    );
    expect(
      () => controller.addStudent(name: 'Ali', age: 0, course: Course.web),
      throwsArgumentError,
    );
  });

  test('Controller keeps id when updating', () async {
    final service = FakeStudentService();
    final controller = StudentController(service);
    const original = Student(
      id: 7,
      name: 'Ali',
      age: 20,
      course: Course.flutter,
    );

    await controller.updateStudent(
      original,
      name: 'Omar',
      age: 21,
      course: Course.backend,
    );

    expect(service.updated?.id, 7);
    expect(service.updated?.name, 'Omar');
    expect(service.updated?.course, Course.backend);
  });
}
