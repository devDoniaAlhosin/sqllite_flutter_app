# Students App — Flutter, BLoC & SharedPreferences

> ## Assignment — Week 16 · Session 32
>
> | Item | Details |
> | ---- | ------- |
> | **Week** | Week 16 |
> | **Session** | Session 32 |
> | **Branch** | `w16-s32-bloc-sharedpreferences` |
> | **Assignment** | Students CRUD with **SharedPreferences** (JSON storage) and **BLoC** state management — layers: **UI → BLoC → Controller → Service → PrefsService → SharedPreferences** |
> | **Student fields** | `id`, `name`, `age`, `course` |
> | **Course enum** | `flutter`, `android`, `ios`, `web`, `backend` |
> | **Packages** | `shared_preferences`, `flutter_bloc`, `equatable` |
>
> - [Week 15 · Session 30 on `main`](https://github.com/devDoniaAlhosin/sqllite_flutter_app) used **SQLite + Provider**.
> - This branch keeps the same UI / Controller / Model idea, but uses **SharedPreferences** for storage and **BLoC** for state (Event → Bloc → State).

A Flutter app that stores **students** locally in **SharedPreferences** as one
JSON string and applies full **CRUD** (Create, Read, Update, Delete), using
**BLoC** for state and a **Controller** for validation.

| Field    | Dart type | Prefs / JSON | Notes |
| -------- | --------- | ------------ | ----- |
| `id`     | `int?`    | `int`        | Assigned via `students_next_id` (null before insert) |
| `name`   | `String`  | `String`     | Required |
| `age`    | `int`     | `int`        | Validated 1–120 in the Controller |
| `course` | `Course` (enum) | `String` | Stored as `course.name`, e.g. `'flutter'` |

`Course` values: `flutter`, `android`, `ios`, `web`, `backend`.

---

## Screenshots

Captured from the Android emulator. Files live in
[`docs/screenshots/`](docs/screenshots/):

| Empty list | Add student (bottom sheet) | Add student (filled) |
| --- | --- | --- |
| <img src="docs/screenshots/01-empty-students-list.png" width="250" alt="Empty students list"> | <img src="docs/screenshots/02-add-student-bottom-sheet.png" width="250" alt="Add student bottom sheet"> | <img src="docs/screenshots/03-add-student-filled.png" width="250" alt="Add student form filled"> |
| Students list | Filter by course (Android) | Edit student |
| <img src="docs/screenshots/04-students-list.png" width="250" alt="Students list with three students"> | <img src="docs/screenshots/05-course-filter-android.png" width="250" alt="Students filtered by Android course"> | <img src="docs/screenshots/06-edit-student-bottom-sheet.png" width="250" alt="Edit student bottom sheet"> |
| Delete confirmation | | |
| <img src="docs/screenshots/07-delete-student-confirm.png" width="250" alt="Delete student confirmation dialog"> | | |

1. **Empty list** — search bar, course chips, empty state with "Add Student".
2. **Add popup** — bottom sheet; **Age (number) + Course on the same line**.
3. **Add filled** — form ready to save.
4. **Students list** — cards with course-colored avatars and badges.
5. **Course filter** — chip selected, list filtered.
6. **Edit popup** — same sheet pre-filled, "Save Changes".
7. **Delete confirmation** — dialog before delete.

---

## 1. Architecture

Each layer has **one job** and only talks to the layer below it:

```mermaid
flowchart TD
    View["VIEW — Screens & Widgets<br/>student_list_screen.dart<br/>student_form_sheet.dart<br/>student_tile.dart"]
    BlocLayer["BLoC — StudentBloc<br/>bloc/student/<br/>events in → emit state"]
    Controller["CONTROLLER — StudentController<br/>controllers/student_controller.dart<br/>validation + build Student"]
    Service["SERVICE — StudentService<br/>services/student_service.dart<br/>JSON CRUD"]
    PrefsHelper["PREFS HELPER — PrefsService<br/>services/prefs_service.dart"]
    Model["MODEL — Student + Course<br/>models/student.dart"]
    SP[("SharedPreferences<br/>key: students → JSON list<br/>key: students_next_id → int")]

    View -->|"context.read.add(Event)<br/>BlocBuilder"| BlocLayer
    BlocLayer -->|"getStudents / addStudent..."| Controller
    Controller -->|"insert / get / update / delete"| Service
    Service -->|"await prefs"| PrefsHelper
    PrefsHelper -->|"getString / setString<br/>getInt / setInt"| SP
    Model -.->|"Student objects"| Controller
    Model -.->|"toMap / fromMap + json"| Service
    BlocLayer -->|"emit(StudentState)"| View
```

### How this maps to familiar names

| Classic name | In this project | File(s) |
| ------------ | --------------- | ------- |
| **View** | Screens & widgets (UI only) | `lib/screens/`, `lib/widgets/` |
| **BLoC (state)** | `StudentBloc` + `StudentEvent` + `StudentState` — Event in, State out | `lib/bloc/student/` |
| **Controller** | `StudentController` — validate name/age, build/edit `Student` | `lib/controllers/student_controller.dart` |
| **Service / Repository** | `StudentService` — CRUD on JSON in prefs | `lib/services/student_service.dart` |
| **Prefs helper** | `PrefsService` — opens SharedPreferences once | `lib/services/prefs_service.dart` |
| **Model** | `Student` + `Course` | `lib/models/student.dart` |

> **BLoC vs Controller:** BLoC decides *what the screen shows* (list, loading, error) and emits state. The Controller decides *business rules* (is name valid? which Student object?). The Service decides *how data is stored* (JSON keys in SharedPreferences).

### The golden rule (who calls what)

```
UI  ──add(Event)──▶  BLoC  ──calls──▶  Controller  ──calls──▶  StudentService  ──calls──▶  PrefsService  ──▶  SharedPreferences
UI  ◀──rebuilds via BlocBuilder / emit(State)──  BLoC  ◀──returns List<Student>──  Controller  ◀──  Service
```

- **UI never** imports `shared_preferences` or prefs keys.
- **BLoC never** reads/writes prefs — only calls the Controller and `emit`s state.
- **Controller never** calls `emit` — only validates and calls the Service.
- **Service** owns keys (`students`, `students_next_id`), JSON encode/decode, CRUD.
- **PrefsService** only wraps `SharedPreferences.getInstance()`.
- **Model** is pure Dart (`toMap` / `fromMap`).

### Compared to other approaches

| | **This branch** | **Provider version** | **`main` (W15 S30)** |
| - | --------------- | -------------------- | -------------------- |
| State | **BLoC** (Event → State) | Provider / `ChangeNotifier` | Provider |
| Storage | SharedPreferences JSON | SharedPreferences JSON | SQLite (`sqflite`) |
| Ask for work | `bloc.add(AddStudent(...))` | `provider.addStudent(...)` | `provider.addStudent(...)` |
| UI rebuild | `BlocBuilder` | `Consumer` / `watch` | `Consumer` / `watch` |
| Helper | `PrefsService` | `PrefsService` | `DatabaseService` |

---

## 2. BLoC in detail (Event / State / Bloc)

Same idea as the lecture folder layout:

```
lib/bloc/student/
├── student_event.dart   # what the UI asks for
├── student_state.dart   # what the screen shows
└── student_bloc.dart    # handles events → emit state
```

### Events — `student_event.dart`

| Event | Meaning |
| ----- | ------- |
| `LoadStudents` | Reload list from SharedPreferences |
| `AddStudent(name, age, course)` | Create |
| `UpdateStudent(original, name, age, course)` | Edit |
| `DeleteStudent(id)` | Remove |
| `SetCourseFilter(course?)` | Course chip |
| `SetSearchQuery(query)` | Search box |
| `ClearFilters` | Clear search + course |

UI example:

```dart
context.read<StudentBloc>().add(
  AddStudent(name: 'Ali', age: 20, course: Course.flutter),
);
```

### State — `student_state.dart`

```dart
class StudentState {
  final List<Student> students;
  final bool isLoading;
  final String? error;
  final Course? selectedCourse;
  final String searchQuery;

  List<Student> get filteredStudents { /* name search */ }
  bool get hasActiveFilters { ... }
}
```

### Bloc — `student_bloc.dart`

```dart
class StudentBloc extends Bloc<StudentEvent, StudentState> {
  StudentBloc(this._controller) : super(const StudentState()) {
    on<LoadStudents>(_onLoadStudents);
    on<AddStudent>(_onAddStudent);
    on<UpdateStudent>(_onUpdateStudent);
    on<DeleteStudent>(_onDeleteStudent);
    on<SetCourseFilter>(_onSetCourseFilter);
    on<SetSearchQuery>(_onSetSearchQuery);
    on<ClearFilters>(_onClearFilters);
  }
}
```

### Side-by-side: BLoC vs Controller vs Service

| Question | **BLoC** | **Controller** | **Service + PrefsService** |
| -------- | -------- | -------------- | -------------------------- |
| Role | State — what the screen shows | Business rules | Storage — SharedPreferences |
| Has Flutter widgets? | Uses `flutter_bloc` | No — plain Dart | No UI |
| Touches prefs keys? | **Never** | **Never** | **Yes** |
| Validates input? | No | **Yes** | No |
| Talks to UI via | `emit(StudentState)` | Return values / throw | Return values |

**One-line summary:**
> UI sends an **Event** → **BLoC** calls **Controller** → Controller asks **Service** → Service writes JSON in **SharedPreferences** → BLoC **emits** new **State** → UI rebuilds with `BlocBuilder`.

### Sequence — adding a student

```mermaid
sequenceDiagram
    actor User
    participant UI as UI (Form/List)
    participant B as StudentBloc
    participant C as StudentController
    participant S as StudentService
    participant SP as SharedPreferences

    User->>UI: Fill form, tap Add Student
    UI->>B: add(AddStudent(name, age, course))
    B->>C: addStudent(...)
    Note over C: Validate name/age<br/>Build Student (id null)
    C->>S: insertStudent(Student)
    Note over S: next id + append + jsonEncode
    S->>SP: setInt(students_next_id)<br/>setString(students, json)
    B->>B: add(LoadStudents)
    B->>C: getStudents()
    C->>S: getStudents()
    S->>SP: getString(students)
    Note over S: jsonDecode → List of Student
    B-->>UI: emit(StudentState(students: ...))
    UI-->>User: List rebuilds
```

---

## 3. How SharedPreferences stores students

```text
SharedPreferences
├── "students"         →  '[{"id":1,"name":"Donia","age":20,"course":"flutter"}, ...]'
└── "students_next_id" →  4
```

| Key | Type | Purpose |
| --- | ---- | ------- |
| `students` | `String` (JSON array) | Whole student list in one value |
| `students_next_id` | `int` | Next free id (like AUTOINCREMENT) |

Data **persists after killing the app**. SharedPreferences is key–value (not SQL). Good for small lists / settings; larger query-heavy data still fits SQLite better (Week 15).

---

## 4. Project structure

```
lib/
├── main.dart                            # BlocProvider + first LoadStudents
├── bloc/student/
│   ├── student_event.dart               # Events the UI dispatches
│   ├── student_state.dart               # State the UI rebuilds from
│   └── student_bloc.dart                # on<Event> handlers → emit
├── models/
│   └── student.dart                     # Student + Course, toMap/fromMap
├── services/
│   ├── prefs_service.dart               # SharedPreferences.getInstance()
│   └── student_service.dart             # CRUD on JSON list
├── controllers/
│   └── student_controller.dart          # Validation + business logic
├── screens/
│   └── student_list_screen.dart         # BlocBuilder list / filters / states
├── theme/
│   ├── app_theme.dart
│   └── course_style.dart
└── widgets/
    ├── student_form_sheet.dart          # Bottom sheet → add(Event)
    └── student_tile.dart

test/
├── widget_test.dart
├── student_controller_test.dart
├── student_bloc_test.dart
└── student_service_prefs_test.dart

docs/screenshots/
```

**Dependencies:** `shared_preferences`, `flutter_bloc`, `equatable` (+ `bloc_test` for tests).

---

## 5. File-by-file

### `lib/main.dart`
```dart
WidgetsFlutterBinding.ensureInitialized();

BlocProvider(
  create: (_) => StudentBloc(
    StudentController(StudentService(PrefsService())),
  )..add(const LoadStudents()),
  child: MaterialApp(home: StudentListScreen()),
)
```
Inside-out: `PrefsService` → `StudentService` → `StudentController` → `StudentBloc`.

### `lib/services/prefs_service.dart`
Only place that calls `SharedPreferences.getInstance()`; caches the instance.

### `lib/services/student_service.dart`

| Method | Prefs work |
| ------ | ---------- |
| `insertStudent` | next id → append → `setString(students, json)` |
| `getStudents({course})` | `getString` → decode → optional course filter → sort |
| `updateStudent` | replace by id → rewrite JSON |
| `deleteStudent` | remove by id → rewrite JSON |

### `lib/controllers/student_controller.dart`
Validates name (trim, not empty) and age (1–120); builds `Student` / `copyWith`; calls Service.

### `lib/bloc/student/*`
State layer: receives events, calls Controller, emits `StudentState`.

### `lib/screens/student_list_screen.dart`
- `BlocBuilder` for list / loading / error / empty
- `context.read<StudentBloc>().add(...)` for actions
- Passes `BlocProvider.value` into the bottom sheet so the form shares the same bloc

### `lib/widgets/student_form_sheet.dart`
On Save → `AddStudent` or `UpdateStudent` event → pop.

---

## 6. CRUD flows (end to end)

### CREATE
```
Tap + → bottom sheet → Add Student
  → add(AddStudent(...))
  → Controller validates + builds Student
  → Service setString('students', json)
  → add(LoadStudents) → emit state → list shows new card
```

### READ
```
App start → add(LoadStudents)
  → getString('students') → jsonDecode → List<Student>
  → emit(StudentState) → UI rebuilds
```

### UPDATE / DELETE
```
Edit → add(UpdateStudent(...)) → rewrite JSON → reload
Delete → confirm → add(DeleteStudent(id)) → rewrite JSON → reload
```

SharedPreferences is the **single source of truth** after every write + reload.

---

## 7. UI experience

- Material 3 light/dark (`ThemeMode.system`)
- Search by name, course chips, stats line
- Pull-to-refresh, swipe-to-delete, bottom-sheet form (Age + Course same line)

---

## 8. Run & test

```bash
git checkout w16-s32-bloc-sharedpreferences
flutter pub get
flutter run
flutter analyze
flutter test
```

> SharedPreferences works on **mobile, desktop, and web** (unlike `sqflite`).
