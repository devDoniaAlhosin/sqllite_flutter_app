import '../models/student.dart';
import 'database_service.dart';

/// CRUD for students. Typed [Student] in/out — raw DB maps never
/// leave this layer. No Flutter / state code here.
class StudentService {
  final DatabaseService _dbService;

  StudentService(this._dbService);

  Future<int> insertStudent(Student student) async {
    final db = await _dbService.database;
    return db.insert(DatabaseService.tableStudents, student.toMap());
  }

  Future<List<Student>> getStudents({Course? course}) async {
    final db = await _dbService.database;
    final rows = await db.query(
      DatabaseService.tableStudents,
      where: course == null ? null : '${DatabaseService.colCourse} = ?',
      whereArgs: course == null ? null : [course.name],
      orderBy: '${DatabaseService.colId} DESC',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<int> updateStudent(Student student) async {
    final db = await _dbService.database;
    return db.update(
      DatabaseService.tableStudents,
      student.toMap(),
      where: '${DatabaseService.colId} = ?',
      whereArgs: [student.id],
    );
  }

  Future<int> deleteStudent(int id) async {
    final db = await _dbService.database;
    return db.delete(
      DatabaseService.tableStudents,
      where: '${DatabaseService.colId} = ?',
      whereArgs: [id],
    );
  }
}
