/// Courses a student can be enrolled in.
///
/// Stored in SharedPreferences JSON as TEXT using [Enum.name]
/// (e.g. `Course.flutter` -> `'flutter'`).
enum Course { flutter, android, ios, web, backend }

extension CourseX on Course {
  /// Display label, e.g. `Course.flutter` -> `Flutter`.
  String get label => switch (this) {
    Course.flutter => 'Flutter',
    Course.android => 'Android',
    Course.ios => 'iOS',
    Course.web => 'Web',
    Course.backend => 'Backend',
  };

  /// Parses a value stored in prefs, falling back to [Course.flutter]
  /// for null/unknown values so old data never crashes the app.
  static Course fromName(String? name) {
    return Course.values.firstWhere(
      (c) => c.name == name,
      orElse: () => Course.flutter,
    );
  }
}

class Student {
  final int? id;
  final String name;
  final int age;
  final Course course;

  const Student({
    this.id,
    required this.name,
    required this.age,
    required this.course,
  });

  /// Converts to a map ready for `jsonEncode` into SharedPreferences.
  Map<String, Object?> toMap() {
    return {'id': id, 'name': name, 'age': age, 'course': course.name};
  }

  factory Student.fromMap(Map<String, Object?> map) {
    return Student(
      id: map['id'] as int?,
      name: map['name'] as String,
      age: map['age'] as int,
      course: CourseX.fromName(map['course'] as String?),
    );
  }

  Student copyWith({int? id, String? name, int? age, Course? course}) {
    return Student(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      course: course ?? this.course,
    );
  }

  @override
  String toString() =>
      'Student(id: $id, name: $name, age: $age, course: ${course.name})';
}
