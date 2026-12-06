import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqllite_w15_s30/main.dart';
import 'package:sqllite_w15_s30/models/student.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App shows Students screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(); // start LoadStudents
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Students'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Search by name...'), findsOneWidget);
    expect(find.text('Add Student'), findsWidgets);
  });

  test('Student toMap/fromMap round-trips Course enum as TEXT', () {
    const student = Student(name: 'Ali', age: 20, course: Course.flutter);

    final map = student.toMap();
    expect(map['course'], 'flutter');

    final restored = Student.fromMap({...map, 'id': 1});
    expect(restored.id, 1);
    expect(restored.name, 'Ali');
    expect(restored.age, 20);
    expect(restored.course, Course.flutter);
  });
}
