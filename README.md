# SQLite Student App — Flutter, Provider & sqflite

> ## 📚 Assignment — Week 15 · Session 30
>
> | Item | Details |
> | ---- | ------- |
> | **Week** | Week 15 |
> | **Session** | Session 30 |
> | **Assignment** | Build a Flutter app with **SQLite (`sqflite`)** local storage, a **Student model** with a **Course enum**, full **CRUD** operations, a **Controller** for business logic, and **Provider** state management split into **UI → Provider → Controller → Service → Database** layers |
> | **Student fields** | `id`, `name`, `age`, `course` |
> | **Course enum** | `flutter`, `android`, `ios`, `web`, `backend` |
> | **Packages** | `sqflite`, `path`, `provider` |

A Flutter app that stores **students** locally in **SQLite** and applies full
**CRUD** operations (Create, Read, Update, Delete), using **Provider** for
state management.

Each student has:

| Field    | Dart type | SQLite type | Notes                                  |
| -------- | --------- | ----------- | -------------------------------------- |
| `id`     | `int?`    | `INTEGER`   | Primary key, `AUTOINCREMENT` (null before insert) |
| `name`   | `String`  | `TEXT`      | Required                               |
| `age`    | `int`     | `INTEGER`   | Validated 1–120 in the form            |
| `course` | `Course` (enum) | `TEXT` | Stored as `course.name`, e.g. `'flutter'` |

`Course` enum values: `flutter`, `android`, `ios`, `web`, `backend`.

---

## Screenshots

Captured from the Android emulator (`Medium_Phone_API_36.1`). Files live in
[`docs/screenshots/`](docs/screenshots/) with descriptive names:

| Empty list | Add student (bottom sheet) | Add student (filled) |
| --- | --- | --- |
| <img src="docs/screenshots/01-empty-students-list.png" width="250" alt="Empty students list"> | <img src="docs/screenshots/02-add-student-bottom-sheet.png" width="250" alt="Add student bottom sheet"> | <img src="docs/screenshots/03-add-student-filled.png" width="250" alt="Add student form filled"> |
| Students list | Filter by course (Android) | Edit student |
| <img src="docs/screenshots/04-students-list.png" width="250" alt="Students list with three students"> | <img src="docs/screenshots/05-course-filter-android.png" width="250" alt="Students filtered by Android course"> | <img src="docs/screenshots/06-edit-student-bottom-sheet.png" width="250" alt="Edit student bottom sheet"> |
| Delete confirmation | | |
| <img src="docs/screenshots/07-delete-student-confirm.png" width="250" alt="Delete student confirmation dialog"> | | |

1. **Empty list** — search bar, course chips, empty state with "Add Student" call-to-action.
2. **Add popup** — small bottom sheet sliding up from the bottom; **Age (number field) + Course on the same line**.
3. **Add filled** — Ahmed, age 22, Android course selected.
4. **Students list** — cards with course-colored avatars and age/course badges (Sara/Web, Ahmed/Android, Donia/Flutter).
5. **Course filter** — Android chip selected, only Ahmed is shown ("1 students • Android").
6. **Edit popup** — same bottom sheet pre-filled, with "Save Changes".
7. **Delete confirmation** — dialog asks before deleting a student ("This cannot be undone").

---

## 1. Architecture

The project follows a layered architecture. Each layer has **one job** and
only talks to the layer directly below it:

```mermaid
flowchart TD
    View["VIEW — Screens & Widgets<br/>student_list_screen.dart<br/>student_form_sheet.dart<br/>student_tile.dart"]
    Provider["PROVIDER — StudentProvider<br/>providers/student_provider.dart<br/>state + notifyListeners"]
    Controller["CONTROLLER — StudentController<br/>controllers/student_controller.dart<br/>validation + business logic"]
    Service["SERVICE / REPOSITORY — StudentService<br/>services/student_service.dart"]
    DbHelper["DB HELPER — DatabaseService<br/>services/database_service.dart"]
    Model["MODEL — Student + Course<br/>models/student.dart"]
    DB[("SQLite — students.db<br/>table: students")]

    View -->|"context.read / watch<br/>addStudent(), loadStudents()..."| Provider
    Provider -->|"getStudents(), addStudent()..."| Controller
    Controller -->|"insertStudent(), getStudents()..."| Service
    Service -->|"await _dbService.database"| DbHelper
    DbHelper -->|"db.insert / query / update / delete"| DB
    Model -.->|"Student objects flow up & down"| Controller
    Model -.->|"toMap() / fromMap()"| Service
```

### How this maps to MVC / familiar names

| Classic name      | In this project                              | File(s) |
| ----------------- | -------------------------------------------- | ------- |
| **View**          | Screens & widgets (UI only, no logic)        | `lib/screens/`, `lib/widgets/` |
| **Provider (state)** | `StudentProvider` (`ChangeNotifier`) — holds state (`students`, `isLoading`, `error`, `selectedCourse`), calls the Controller, then `notifyListeners()` | `lib/providers/student_provider.dart` |
| **Controller**    | `StudentController` — business logic: validates input (name/age), builds/edits `Student` objects, decides which Service call to make. Plain Dart, no `notifyListeners()`, no SQL | `lib/controllers/student_controller.dart` |
| **Service / Repository** | `StudentService` — the CRUD operations | `lib/services/student_service.dart` |
| **DB Helper / DAO** | `DatabaseService` — opens the DB, creates the table | `lib/services/database_service.dart` |
| **Model**         | `Student` class + `Course` enum              | `lib/models/student.dart` |

> **Controller vs Provider:** the Controller decides *what should happen*
> (is this input valid? which operation? what `Student` gets saved?), the
> Provider decides *what the screen shows* (list, spinner, error) and
> notifies the UI when it changes.

### The golden rule (who calls what)

```
UI  ──calls──▶  Provider  ──calls──▶  Controller  ──calls──▶  StudentService  ──calls──▶  DatabaseService  ──calls──▶  SQLite
UI  ◀─rebuilds when notifyListeners() fires─  Provider  ◀──returns List<Student>──  Controller  ◀──  Service
```

- **UI never** imports `sqflite` and never writes SQL.
- **Provider never** opens the database, never writes SQL, and holds no
  business rules — it only calls `StudentController` and updates state.
- **Controller never** calls `notifyListeners()` and never writes SQL — it
  validates input, builds `Student` objects, and calls `StudentService`.
- **Service never** calls `notifyListeners()` and knows nothing about Flutter
  widgets — it only converts `Student` ⇄ DB rows.
- **DatabaseService never** contains student business logic — it only opens
  the DB, creates the table, and hands out the `Database` object.
- **Model never** imports Flutter or SQLite — it is pure Dart.

---

## 2. Inside the Provider, Controller and Service — what each one does

The three middle layers are the heart of the app. They look similar (all
have `add / get / update / delete` methods) but they do **completely
different jobs**:

- **Provider = state.** It owns what the screen shows right now
  (`students`, `isLoading`, `error`, `selectedCourse`) and tells the UI
  *"something changed, rebuild"* via `notifyListeners()`. It contains **no
  business rules** and **no SQL**.
- **Controller = business logic.** It receives operations from the Provider,
  validates them (name not empty, age 1–120), builds/edits the `Student`
  object, and decides which Service call to make. Plain Dart — **no
  `notifyListeners()`, no SQL**.
- **Service = data work.** It owns *how* students are saved and loaded. It
  converts `Student` ⇄ DB rows (`toMap()` / `fromMap()`) and runs the actual
  `sqflite` calls. It contains **no Flutter state** and never calls
  `notifyListeners()`.

```mermaid
flowchart LR
    subgraph UI_Layer ["UI Layer — View"]
        ListScreen["StudentListScreen<br/>Consumer / context.watch"]
        FormScreen["StudentFormSheet<br/>context.read on Save"]
    end

    subgraph Provider_Layer ["Provider Layer — State"]
        Provider["StudentProvider<br/>ChangeNotifier"]
        State["State it owns:<br/>_students List of Student<br/>_isLoading bool<br/>_error String?<br/>_selectedCourse Course?"]
        Notify["notifyListeners()<br/>UI rebuilds"]
        Provider --- State
        Provider --- Notify
    end

    subgraph Controller_Layer ["Controller Layer — Business Logic"]
        Controller["StudentController<br/>getStudents()<br/>addStudent() - validate + build Student<br/>updateStudent() - copyWith same id<br/>deleteStudent()"]
    end

    subgraph Service_Layer ["Service Layer — Data / CRUD"]
        StudentSvc["StudentService<br/>insertStudent()<br/>getStudents()<br/>updateStudent()<br/>deleteStudent()"]
        Convert["Convert:<br/>Student.toMap() going in<br/>Student.fromMap() coming out"]
        StudentSvc --- Convert
    end

    subgraph DB_Layer ["DB Layer — SQLite"]
        DatabaseSvc["DatabaseService<br/>open DB once, CREATE TABLE"]
        DB[("students.db<br/>students table")]
        DatabaseSvc --- DB
    end

    ListScreen -->|"watch: rebuild on change"| Provider
    FormScreen -->|"read: addStudent / updateStudent"| Provider
    ListScreen -->|"read: deleteStudent / setCourseFilter"| Provider
    Provider -->|"await operations<br/>NO logic, NO SQL here"| Controller
    Controller -->|"validated Student / id<br/>insertStudent, getStudents..."| StudentSvc
    StudentSvc -->|"await _dbService.database<br/>then db.insert/query/update/delete"| DatabaseSvc
    StudentSvc -.->|"returns List of Student / row id"| Controller
    Controller -.->|"returns result"| Provider
    Provider -.->|"notifyListeners after every change"| ListScreen
```

### Same operation, three different responsibilities

Example — **adding a student**, split by layer:

```mermaid
sequenceDiagram
    actor User
    participant UI as UI (Form/List)
    participant P as StudentProvider (Provider)
    participant C as StudentController (Controller)
    participant S as StudentService (Service)
    participant D as DatabaseService
    participant DB as SQLite (students.db)

    User->>UI: Fill form, tap Add Student
    UI->>P: context.read.addStudent(name, age, course)
    P->>C: addStudent(name, age, course)
    Note over C: Validate name/age<br/>Build the Student object
    C->>S: insertStudent(Student)
    Note over S: student.toMap()<br/>enum -> TEXT 'flutter'
    S->>D: await _dbService.database
    D-->>S: Database (opened once, table created)
    S->>DB: db.insert('students', map)
    DB-->>S: new id (e.g. 1)
    S-->>C: new id
    C-->>P: done
    P->>C: getStudents() to reload
    C->>S: getStudents()
    S->>DB: db.query('students', orderBy id DESC)
    DB-->>S: rows (Maps)
    Note over S: rows.map(Student.fromMap)<br/>TEXT 'flutter' -> Course.flutter
    S-->>C: List of Student
    C-->>P: List of Student
    Note over P: _students = list<br/>_isLoading = false
    P-->>UI: notifyListeners()
    UI-->>User: List rebuilds, new student visible
```

### Side-by-side comparison

| Question | **Provider** (`StudentProvider`) | **Controller** (`StudentController`) | **Service** (`StudentService` + `DatabaseService`) |
| -------- | -------------------------------- | ------------------------------------ | -------------------------------------------------- |
| Role | **State** — what the screen shows | **Controller** — business logic / rules | **Repository / DAO** — talks to the database |
| Has Flutter? | Yes — `ChangeNotifier`, `notifyListeners()` | No — plain Dart class | No UI/state — only `sqflite` data work |
| Has SQL / `sqflite`? | **Never** | **Never** | **Yes** — `db.insert/query/update/delete`, `CREATE TABLE` |
| Validates input? | No | **Yes** — name not empty, age 1–120, trim, keep `id` on edit | No |
| Methods | `loadStudents()`, `addStudent()`, `updateStudent()`, `deleteStudent()`, `setCourseFilter()` | `getStudents()`, `addStudent()`, `updateStudent()`, `deleteStudent()` | `insertStudent()`, `getStudents()`, `updateStudent()`, `deleteStudent()`, `database` getter |
| Returns to caller | Nothing — updates state + `notifyListeners()` | Values / throws `ArgumentError` on bad input | Values — `int` (new id / rows affected), `List<Student>` |
| On error | Catches it → sets `_error`, UI shows message | Throws validation errors up | Throws DB errors up |
| Created in | `main.dart` via `ChangeNotifierProvider` | `main.dart`, injected into the Provider | `main.dart`, injected into the Controller |

**One-line summary:**
> UI asks the **Provider** → Provider asks the **Controller** → Controller
> validates and asks the **Service** → Service asks **DatabaseService** for
> the DB → `sqflite` does the work → result flows back → Provider calls
> `notifyListeners()` → UI rebuilds.

---

## 3. Project structure

```
lib/
├── main.dart                        # App entry + Provider wiring (dependency injection)
├── models/
│   └── student.dart                 # Student model + Course enum, toMap()/fromMap()
├── services/
│   ├── database_service.dart        # DB helper: opens students.db, CREATE TABLE
│   └── student_service.dart         # CRUD: insert / query / update / delete
├── controllers/
│   └── student_controller.dart      # Controller: validation + business logic
├── providers/
│   └── student_provider.dart        # Provider: state + notifyListeners()
├── screens/
│   └── student_list_screen.dart     # Search, filter chips, stats, swipe-delete, states
├── theme/
│   ├── app_theme.dart               # Light/dark Material 3 theme, spacing & radius tokens
│   └── course_style.dart            # Icon + color per Course (UI only)
└── widgets/
    ├── student_form_sheet.dart     # Small bottom-sheet popup: name, age+course row
    └── student_tile.dart            # Card row: avatar, age/course badges, delete

test/
├── widget_test.dart                 # Smoke test + Student toMap/fromMap round-trip test
├── student_controller_test.dart     # Controller validation tests (fake service)
└── student_provider_test.dart       # Provider search/filter tests (fake service)

docs/
└── screenshots/                     # App screenshots used in this README (01-… to 06-…)
```

**Dependencies** (`pubspec.yaml`): `sqflite` (SQLite), `path` (builds the DB
file path), `provider` (state management).

---

## 4. File-by-file: what each file does and calls

### `lib/main.dart` — wiring / dependency injection
Builds the object graph once at startup and immediately loads the data:

```dart
ChangeNotifierProvider(
  create: (_) => StudentProvider(
    StudentController(StudentService(DatabaseService())),
  )..loadStudents(),
  child: MaterialApp(home: StudentListScreen()),
)
```

Reading inside-out: `DatabaseService` → injected into `StudentService` →
injected into `StudentController` → injected into `StudentProvider` →
provided to the whole widget tree.
`..loadStudents()` runs the first **Read** as soon as the app starts.

### `lib/models/student.dart` — Model
- `enum Course { flutter, android, ios, web, backend }` with a `label`
  extension (`Course.flutter.label == 'Flutter'`) for display, and
  `CourseX.fromName()` to parse DB text safely (unknown value → `flutter`).
- `Student.toMap()` — converts a student to a DB row:
  `{'id': id, 'name': name, 'age': age, 'course': course.name}`.
- `Student.fromMap()` — converts a DB row back to a `Student`
  (TEXT `'flutter'` → `Course.flutter`).
- `copyWith()` — used by the Controller to edit fields while keeping the `id`.

### `lib/services/database_service.dart` — DB helper
- Constants for the DB name (`students.db`), version (`1`), table (`students`)
  and column names — the **only** file that knows them.
- `database` getter lazily opens the DB once and caches it:
  `getDatabasesPath()` + `join(path, 'students.db')` → `openDatabase(...)`.
- `onCreate` runs the schema:

```sql
CREATE TABLE students (
  id     INTEGER PRIMARY KEY AUTOINCREMENT,
  name   TEXT    NOT NULL,
  age    INTEGER NOT NULL,
  course TEXT    NOT NULL
)
```

### `lib/services/student_service.dart` — CRUD service
Receives a `DatabaseService` in its constructor. Every method first does
`final db = await _dbService.database;` and then runs **one** sqflite call:

| Method | sqflite call | Returns |
| ------ | ------------ | ------- |
| `insertStudent(Student)` | `db.insert(table, student.toMap())` | new row `id` |
| `getStudents({Course? course})` | `db.query(table, where: 'course = ?', orderBy: 'id DESC')` | `List<Student>` via `Student.fromMap` |
| `updateStudent(Student)` | `db.update(table, map, where: 'id = ?')` | rows affected |
| `deleteStudent(int id)` | `db.delete(table, where: 'id = ?')` | rows affected |

Raw `Map<String, Object?>` rows never leave this file — callers only see
`Student` objects.

### `lib/controllers/student_controller.dart` — Controller
Plain Dart class (no Flutter, no `ChangeNotifier`). Receives a
`StudentService` in its constructor. This is where the **rules** live:

- `_validateName()` — trims the name, throws `ArgumentError` if empty.
- `_validateAge()` — throws `ArgumentError` unless age is 1–120.
- `addStudent(name, age, course)` — validates, builds a new `Student`
  (id still null), calls `StudentService.insertStudent()`.
- `updateStudent(original, {name, age, course})` — checks `original.id`,
  builds `original.copyWith(...)` with the validated values, calls
  `StudentService.updateStudent()`.
- `getStudents({course})` / `deleteStudent(id)` — pass through to the Service.

### `lib/providers/student_provider.dart` — Provider (state)
Extends `ChangeNotifier`. Holds the state the UI renders. It calls the
**Controller** (never the Service or DB directly):

```dart
List<Student> _students;   // the list shown on screen
bool _isLoading;           // spinner on/off
String? _error;            // error message, if any
Course? _selectedCourse;   // active filter (null = All)
```

Its methods are what the UI calls; each one calls the matching Controller
method, then reloads the list and calls `notifyListeners()` so the UI
rebuilds. All Controller calls are wrapped in `try/catch` → failures set
`_error` instead of crashing.

| Provider method | Calls in Controller | Then |
| --------------- | ------------------- | ---- |
| `loadStudents()` | `getStudents(course: _selectedCourse)` | updates `_students`, notifies |
| `addStudent(name, age, course)` | `addStudent(name, age, course)` | reloads list |
| `updateStudent(original, {name, age, course})` | `updateStudent(original, ...)` | reloads list |
| `deleteStudent(int id)` | `deleteStudent(id)` | reloads list |
| `setCourseFilter(Course?)` | — (sets `_selectedCourse`) | calls `loadStudents()` |
| `setSearchQuery(String)` / `clearFilters()` | — (in-memory name search on loaded list) | `notifyListeners()`; UI reads `filteredStudents` |

### `lib/screens/student_list_screen.dart` — View (list)
- `Consumer<StudentProvider>` rebuilds the body: spinner while `isLoading`,
  error text if `error != null`, "No students yet" if empty, otherwise a
  `ListView` of `StudentTile`s.
- **Watch vs read:** `context.watch<StudentProvider>()` in the filter bar
  (rebuilds when state changes) vs `context.read<StudentProvider>()` inside
  button callbacks (one-shot call, no rebuild subscription).
- Tapping a tile → opens the bottom-sheet popup `StudentFormSheet(student: student)` (edit).
- Delete icon → confirm dialog → `context.read<...>().deleteStudent(id)`.
- Filter chips (`All` + one per `Course`) → `setCourseFilter(course)`.
- `+` FAB → opens `StudentFormSheet()` bottom sheet with no student (add).

### `lib/widgets/student_form_sheet.dart` — View (add/edit popup)
Small modal **bottom sheet** (`showModalBottomSheet`, slides up from the
bottom, drag handle + close button, lifts above the keyboard). One sheet
for both add and edit: `student == null` → add mode, otherwise edit mode
(fields pre-filled). Layout: full-width **Name**, then **Age + Course on
the same line** — Age is a number-only field (numeric keyboard,
`digitsOnly`, max 3 digits) beside the Course dropdown. On **Save** it
validates the form, then:

- Add: `provider.addStudent(name: ..., age: ..., course: ...)`
- Edit: `provider.updateStudent(student, name: ..., age: ..., course: ...)` — the Controller builds the `copyWith()`

…then `Navigator.pop()` returns to the list, which already shows the fresh
data because the provider reloaded and notified.

### `lib/widgets/student_tile.dart` — View (one row)
Pure presentation: circle avatar with the first letter, `name`, subtitle
`Age: 20 • Flutter`, and a delete `IconButton`. It receives `onTap` /
`onDelete` callbacks — it calls nothing itself.

---

## 5. How each CRUD operation flows (end to end)

### CREATE — add a student
```
Tap "+" (list screen)
  → Bottom sheet slides up → fill name, age (number) + Course on one line → tap "Add Student"
  → context.read<StudentProvider>().addStudent(name, age, course)
  → StudentController.addStudent(...) validates + builds Student(name, age, course)  // id still null
  → StudentService.insertStudent(student)
  → student.toMap()  →  {'id': null, 'name': 'Ali', 'age': 20, 'course': 'flutter'}
  → DatabaseService.database  →  db.insert('students', map)    // SQLite assigns id
  → Provider calls loadStudents() → getStudents() → notifyListeners()
  → List screen rebuilds and shows the new student
```

### READ — load / show students
```
App start: main.dart runs StudentProvider(...)..loadStudents()
  → Provider: _isLoading = true → notifyListeners()   (UI shows spinner)
  → StudentController.getStudents(course: _selectedCourse)
  → StudentService.getStudents(course: _selectedCourse)
  → db.query('students', orderBy: 'id DESC')
  → rows.map(Student.fromMap)  →  List<Student>        ('flutter' → Course.flutter)
  → Provider: _students = result, _isLoading = false → notifyListeners()
  → UI rebuilds with the list
```
The **course filter** is the same Read with a `WHERE` clause:
chip tap → `setCourseFilter(Course.web)` → `loadStudents()` →
`db.query(..., where: 'course = ?', whereArgs: ['web'])`.

### UPDATE — edit a student
```
Tap a StudentTile
  → Bottom sheet slides up, pre-filled → edit → "Save Changes"
  → provider.updateStudent(student, name: ..., age: ..., course: ...)
  → StudentController validates + student.copyWith(...)  // same id
  → StudentService.updateStudent(updatedStudent)
  → db.update('students', student.toMap(), where: 'id = ?', whereArgs: [id])
  → Provider reloads list → notifyListeners() → UI shows updated row
```

### DELETE — remove a student
```
Tap delete icon on a StudentTile
  → Confirm dialog ("Delete student?")
  → context.read<StudentProvider>().deleteStudent(student.id!)
  → StudentController.deleteStudent(id)
  → StudentService.deleteStudent(id)
  → db.delete('students', where: 'id = ?', whereArgs: [id])
  → Provider reloads list → notifyListeners() → row disappears
```

Because every write is followed by `loadStudents()`, the UI is always a
fresh read from SQLite — the database is the single source of truth, and
data **persists after killing/restarting the app**.

---

## 6. UI, experience & future expansion

**Experience features**

- Material 3 light **and** dark themes (`ThemeMode.system`) from one seed
  color in `lib/theme/app_theme.dart`; consistent spacing/radius tokens
  (`AppSpacing`, `AppRadius`) instead of magic numbers.
- Student list: live **search by name**, course filter chips with icons,
  a stats line ("Showing X of Y • Web"), pull-to-refresh, swipe-to-delete
  (with confirm dialog), and dedicated loading / error-with-retry /
  empty / no-results states.
- Student cards show a course-colored avatar plus age & course badges;
  add/edit is a small **bottom-sheet popup** with Age (number-only) and
  Course side-by-side on one line.

**How to expand later (by design)**

| Want to add... | Change only... |
| -------------- | -------------- |
| A new course | One value in `Course` enum + one icon/color entry in `lib/theme/course_style.dart` — chips, picker, badges and DB filter pick it up automatically (stored as TEXT, no migration needed) |
| A new student field (e.g. `email`) | `Student` model + `CREATE TABLE`/DB version bump in `DatabaseService` + one form field; Provider/Controller/Service signatures stay the same shape |
| Server sync later | A new `StudentService` implementation (same CRUD methods) — Controller, Provider and UI don't change |
| New screens (details, stats) | Read state via `context.watch<StudentProvider>()`; add routes in `main.dart` |
| Rebrand / redesign | `lib/theme/app_theme.dart` only |

Search currently filters the loaded list in the Provider
(`filteredStudents`); if the dataset grows, move it into
`StudentService.getStudents()` as a SQL `LIKE` query — no UI change needed.

---

## 7. Run & test

```bash
flutter pub get
flutter run          # use an Android emulator/device or iOS — sqflite does NOT run on web
flutter analyze
flutter test
```

> `sqflite` is mobile/desktop only. Running on Chrome/Edge will fail to load
> students (the provider catches it and shows the error state instead of
> crashing).
