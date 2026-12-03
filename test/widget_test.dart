import 'package:flutter_test/flutter_test.dart';

import 'package:sqllite_w15_s30/main.dart';
import 'package:sqllite_w15_s30/models/student.dart';

void main() {
  testWidgets('App shows Students screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Students'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Search by name...'), findsOneWidget);
    expect(find.text('Add Student'), findsOneWidget);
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
