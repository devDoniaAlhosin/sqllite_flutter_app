# SharedPreferences Student App — Flutter, BLoC & shared_preferences

> ## Assignment — Week 16 · Session 32
>
> | Item | Details |
> | ---- | ------- |
> | **Week** | Week 16 |
> | **Session** | Session 32 |
> | **Branch** | `w16-s32-sharedpreferences-students-app` |
> | **Assignment** | Students CRUD with **SharedPreferences** (JSON) + **BLoC** state — layers: **UI → BLoC → Controller → Service → PrefsService → SharedPreferences** |
> | **Student fields** | `id`, `name`, `age`, `course` |
> | **Course enum** | `flutter`, `android`, `ios`, `web`, `backend` |
> | **Packages** | `shared_preferences`, `flutter_bloc`, `equatable` |
>
> Storage matches the SharedPreferences lecture. State uses **BLoC** (events + states) instead of Provider.

A Flutter app that stores **students** locally in **SharedPreferences** as one
JSON string and applies full **CRUD**, using **BLoC** for state and a
**Controller** for validation.

| Field    | Dart type | Prefs / JSON | Notes |
| -------- | --------- | ------------ | ----- |
| `id`     | `int?`    | `int`        | Assigned via `students_next_id` |
| `name`   | `String`  | `String`     | Required |
| `age`    | `int`     | `int`        | Validated 1–120 |
| `course` | `Course`  | `String`     | Stored as `course.name` |

---

## Screenshots

| Empty list | Add student (bottom sheet) | Add student (filled) |
| --- | --- | --- |
| <img src="docs/screenshots/01-empty-students-list.png" width="250" alt="Empty students list"> | <img src="docs/screenshots/02-add-student-bottom-sheet.png" width="250" alt="Add student bottom sheet"> | <img src="docs/screenshots/03-add-student-filled.png" width="250" alt="Add student form filled"> |
| Students list | Filter by course (Android) | Edit student |
| <img src="docs/screenshots/04-students-list.png" width="250" alt="Students list"> | <img src="docs/screenshots/05-course-filter-android.png" width="250" alt="Course filter"> | <img src="docs/screenshots/06-edit-student-bottom-sheet.png" width="250" alt="Edit student"> |
| Delete confirmation | | |
| <img src="docs/screenshots/07-delete-student-confirm.png" width="250" alt="Delete confirm"> | | |

---

## 1. Architecture

```mermaid
flowchart TD
    View["VIEW — Screens & Widgets"]
    Bloc["BLoC — StudentBloc<br/>events in → state out"]
    Controller["CONTROLLER — StudentController<br/>validation"]
    Service["SERVICE — StudentService<br/>JSON CRUD"]
    Prefs["PREFS HELPER — PrefsService"]
    Model["MODEL — Student + Course"]
    SP[("SharedPreferences<br/>students + students_next_id")]

    View -->|"context.read.add(Event)"| Bloc
    Bloc -->|"getStudents / addStudent..."| Controller
    Controller -->|"insert / get / update / delete"| Service
    Service -->|"await prefs"| Prefs
    Prefs -->|"getString / setString"| SP
    Model -.-> Controller
    Model -.-> Service
    Bloc -->|"emit(StudentState)"| View
```

### Layer map

| Classic name | In this project | File(s) |
| ------------ | --------------- | ------- |
| **View** | Screens & widgets | `lib/screens/`, `lib/widgets/` |
| **BLoC (state)** | `StudentBloc` + `StudentEvent` + `StudentState` | `lib/bloc/student/` |
| **Controller** | `StudentController` | `lib/controllers/student_controller.dart` |
| **Service** | `StudentService` (JSON in prefs) | `lib/services/student_service.dart` |
| **Prefs helper** | `PrefsService` | `lib/services/prefs_service.dart` |
| **Model** | `Student` + `Course` | `lib/models/student.dart` |

### Golden rule

```
UI ──add(Event)──▶ BLoC ──▶ Controller ──▶ StudentService ──▶ PrefsService ──▶ SharedPreferences
UI ◀── BlocBuilder / emit(State) ── BLoC ◀── List<Student> ── Controller ◀── Service
```

- **UI** only dispatches events / rebuilds from state — never imports `shared_preferences`.
- **BLoC** holds state and calls the Controller — never touches prefs keys.
- **Controller** validates — never calls `emit`.
- **Service** owns JSON keys and CRUD.
- **PrefsService** only wraps `SharedPreferences.getInstance()`.

### BLoC vs Provider (what changed)

| | **This branch (BLoC)** | **Earlier on this branch (Provider)** |
| - | ---------------------- | ------------------------------------- |
| Package | `flutter_bloc` | `provider` |
| Ask for work | `bloc.add(AddStudent(...))` | `provider.addStudent(...)` |
| UI data | `StudentState` via `BlocBuilder` | getters + `notifyListeners` |
| Files | `student_event.dart`, `student_state.dart`, `student_bloc.dart` | `student_provider.dart` |

Storage (SharedPreferences) is the same.

---

## 2. BLoC pieces

### Events (`student_event.dart`) — what the UI asks for

| Event | Meaning |
| ----- | ------- |
| `LoadStudents` | Reload list from prefs |
| `AddStudent` | Create |
| `UpdateStudent` | Edit |
| `DeleteStudent` | Remove by id |
| `SetCourseFilter` | Filter chip |
| `SetSearchQuery` | Search box |
| `ClearFilters` | Reset search + course |

### State (`student_state.dart`) — what the screen shows

```dart
students, isLoading, error, selectedCourse, searchQuery
// + filteredStudents / hasActiveFilters helpers
```

### Bloc (`student_bloc.dart`) — handles events

```dart
StudentBloc(controller) : super(const StudentState()) {
  on<LoadStudents>(_onLoadStudents);
  on<AddStudent>(_onAddStudent);
  // ...
}
```

Example — add student:

```mermaid
sequenceDiagram
    actor User
    participant UI
    participant B as StudentBloc
    participant C as Controller
    participant S as StudentService
    participant SP as SharedPreferences

    User->>UI: Tap Add Student
    UI->>B: add(AddStudent(...))
    B->>C: addStudent(...)
    C->>S: insertStudent(...)
    S->>SP: setString(students, json)
    B->>B: add(LoadStudents)
    B->>C: getStudents()
    C->>S: getStudents()
    S->>SP: getString(students)
    B-->>UI: emit(StudentState(students: ...))
```

---

## 3. SharedPreferences storage

```text
SharedPreferences
├── "students"         →  '[{"id":1,"name":"Donia","age":20,"course":"flutter"}, ...]'
└── "students_next_id" →  4
```

| | SharedPreferences (this branch) | SQLite (`main` W15) |
| - | -------------------------------- | ------------------- |
| Package | `shared_preferences` | `sqflite` |
| Shape | One JSON string | SQL table |
| IDs | `students_next_id` | `AUTOINCREMENT` |
| Web | Works | Not supported |

---

## 4. Project structure

```
lib/
├── main.dart                         # BlocProvider + LoadStudents
├── bloc/student/
│   ├── student_event.dart
│   ├── student_state.dart
│   └── student_bloc.dart
├── models/student.dart
├── services/
│   ├── prefs_service.dart
│   └── student_service.dart
├── controllers/student_controller.dart
├── screens/student_list_screen.dart
├── theme/
└── widgets/
    ├── student_form_sheet.dart
    └── student_tile.dart

test/
├── widget_test.dart
├── student_controller_test.dart
├── student_bloc_test.dart
└── student_service_prefs_test.dart
```

**Wiring in `main.dart`:**

```dart
BlocProvider(
  create: (_) => StudentBloc(
    StudentController(StudentService(PrefsService())),
  )..add(const LoadStudents()),
  child: MaterialApp(home: StudentListScreen()),
)
```

**UI examples:**

```dart
// dispatch
context.read<StudentBloc>().add(const LoadStudents());

// rebuild
BlocBuilder<StudentBloc, StudentState>(
  builder: (context, state) => Text('${state.students.length}'),
)
```

---

## 5. CRUD (same UI, BLoC events)

**CREATE** — form → `add(AddStudent(...))` → Controller → Service `setString` → `LoadStudents` → UI  
**READ** — start / refresh → `add(LoadStudents)` → `getString` + `jsonDecode`  
**UPDATE / DELETE** — `UpdateStudent` / `DeleteStudent` → rewrite JSON list → reload  

---

## 6. Run & test

```bash
git checkout w16-s32-sharedpreferences-students-app
flutter pub get
flutter run
flutter analyze
flutter test
```

> SharedPreferences works on mobile, desktop, and web.
