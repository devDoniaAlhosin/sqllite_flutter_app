import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqllite_w15_s30/models/student.dart';
import 'package:sqllite_w15_s30/services/prefs_service.dart';
import 'package:sqllite_w15_s30/services/student_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('StudentService CRUD persists in SharedPreferences JSON', () async {
    final service = StudentService(PrefsService());

    final id = await service.insertStudent(
      const Student(name: 'Donia', age: 20, course: Course.flutter),
    );
    expect(id, 1);

    var list = await service.getStudents();
    expect(list.length, 1);
    expect(list.first.name, 'Donia');
    expect(list.first.course, Course.flutter);

    await service.updateStudent(
      list.first.copyWith(name: 'Donia A', age: 21, course: Course.web),
    );
    list = await service.getStudents();
    expect(list.first.name, 'Donia A');
    expect(list.first.course, Course.web);

    final webOnly = await service.getStudents(course: Course.web);
    expect(webOnly.length, 1);

    await service.deleteStudent(id);
    expect(await service.getStudents(), isEmpty);
  });
}
