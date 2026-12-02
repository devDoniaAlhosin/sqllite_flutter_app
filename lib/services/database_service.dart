import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Low-level SQLite setup. The only place that knows the DB file,
/// table, and column names.
class DatabaseService {
  static const String dbName = 'students.db';
  static const int dbVersion = 1;

  static const String tableStudents = 'students';
  static const String colId = 'id';
  static const String colName = 'name';
  static const String colAge = 'age';
  static const String colCourse = 'course';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, dbName);

    return openDatabase(
      path,
      version: dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableStudents (
            $colId INTEGER PRIMARY KEY AUTOINCREMENT,
            $colName TEXT NOT NULL,
            $colAge INTEGER NOT NULL,
            $colCourse TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
