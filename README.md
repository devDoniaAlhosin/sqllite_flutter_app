# Students App — Flutter, Provider & SharedPreferences

> ## Assignment — Week 16 · Session 32
>
> | Item | Details |
> | ---- | ------- |
> | **Week** | Week 16 |
> | **Session** | Session 32 |
> | **Branch** | `w16-s32-sharedpreferences-students-app` |
> | **Assignment** | Same Students CRUD UI, but store data with **SharedPreferences** (JSON) instead of SQLite — layers stay **UI → Provider → Controller → Service → PrefsService → SharedPreferences** |
> | **Student fields** | `id`, `name`, `age`, `course` |
> | **Course enum** | `flutter`, `android`, `ios`, `web`, `backend` |
> | **Packages** | `shared_preferences`, `provider` |
>
> Previous lecture ([Week 15 · Session 30 on `main`](https://github.com/devDoniaAlhosin/sqllite_flutter_app)) used **SQLite (`sqflite`)**. This branch swaps only the **storage layer**.

A Flutter app that stores **students** locally in **SharedPreferences** as a
JSON list and applies full **CRUD** (Create, Read, Update, Delete), using
**Provider** for state and a **Controller** for validation.

Each student has:

| Field    | Dart type | Prefs / JSON | Notes |
| -------- | --------- | ------------ | ----- |
| `id`     | `int?`    | `int`        | Assigned via `students_next_id` (null before insert) |
| `name`   | `String`  | `String`     | Required |
| `age`    | `int`     | `int`        | Validated 1–120 |
| `course` | `Course` (enum) | `String` | Stored as `course.name`, e.g. `'flutter'` |

`Course` enum values: `flutter`, `android`, `ios`, `web`, `backend`.

---

## Screenshots

UI is the same as Week 15 (list, bottom-sheet form, filters). Only storage
changed. Files live in [`docs/screenshots/`](docs/screenshots/):

| Empty list | Add student (bottom sheet) | Add student (filled) |
| --- | --- | --- |
| <img src="docs/screenshots/01-empty-students-list.png" width="250" alt="Empty students list"> | <img src="docs/screenshots/02-add-student-bottom-sheet.png" width="250" alt="Add student bottom sheet"> | <img src="docs/screenshots/03-add-student-filled.png" width="250" alt="Add student form filled"> |
| Students list | Filter by course (Android) | Edit student |
| <img src="docs/screenshots/04-students-list.png" width="250" alt="Students list with three students"> | <img src="docs/screenshots/05-course-filter-android.png" width="250" alt="Students filtered by Android course"> | <img src="docs/screenshots/06-edit-student-bottom-sheet.png" width="250" alt="Edit student bottom sheet"> |
| Delete confirmation | | |
| <img src="docs/screenshots/07-delete-student-confirm.png" width="250" alt="Delete student confirmation dialog"> | | |

---

## 1. Architecture

```mermaid
flowchart TD
    View["VIEW — Screens & Widgets"]
    Provider["PROVIDER — StudentProvider<br/>state + notifyListeners"]
    Controller["CONTROLLER — StudentController<br/>validation + business logic"]
    Service["SERVICE — StudentService<br/>CRUD on JSON list"]
    Prefs["PREFS HELPER — PrefsService<br/>SharedPreferences.getInstance"]
    Model["MODEL — Student + Course"]
    SP[("SharedPreferences<br/>key: students JSON<br/>key: students_next_id")]

    View -->|"context.read / watch"| Provider
    Provider -->|"getStudents / addStudent..."| Controller
    Controller -->|"insert / get / update / delete"| Service
    Service -->|"await prefs"| Prefs
    Prefs -->|"getString / setString / getInt / setInt"| SP
    Model -.->|"Student objects"| Controller
    Model -.->|"toMap / fromMap + jsonEncode"| Service
```

### How this maps to familiar names

| Classic name | In this project | File(s) |
| ------------ | --------------- | ------- |
| **View** | Screens & widgets | `lib/screens/`, `lib/widgets/` |
| **Provider (state)** | `StudentProvider` | `lib/providers/student_provider.dart` |
| **Controller** | `StudentController` — validate, build `Student` | `lib/controllers/student_controller.dart` |
| **Service / Repository** | `StudentService` — CRUD on JSON in prefs | `lib/services/student_service.dart` |
| **Prefs helper** | `PrefsService` — opens SharedPreferences once | `lib/services/prefs_service.dart` |
| **Model** | `Student` + `Course` | `lib/models/student.dart` |

### The golden rule (who calls what)

```
UI ──▶ Provider ──▶ Controller ──▶ StudentService ──▶ PrefsService ──▶ SharedPreferences
UI ◀─ notifyListeners() ─ Provider ◀── List<Student> ── Controller ◀── Service
```

- **UI never** imports `shared_preferences`.
- **Provider never** reads prefs keys — only calls the Controller.
- **Controller never** calls `notifyListeners()` and never touches prefs — only validates and calls the Service.
- **Service** owns keys (`students`, `students_next_id`), JSON encode/decode, and CRUD.
- **PrefsService** only wraps `SharedPreferences.getInstance()`.
- **Model** is pure Dart (`toMap` / `fromMap`).

### SharedPreferences vs SQLite (Week 15)

| | **This branch (W16 S32)** | **`main` (W15 S30)** |
| - | ------------------------- | -------------------- |
| Package | `shared_preferences` | `sqflite` + `path` |
| Storage | Key–value (one JSON string for all students) | SQL table `students` |
| Helper | `PrefsService` | `DatabaseService` |
| IDs | `students_next_id` counter | `AUTOINCREMENT` |
| Filter by course | Read list → filter in Dart | `WHERE course = ?` |
| Best for | Small settings / small lists | Larger structured data / queries |

Same UI, Provider, Controller, and Model — **only the Service + helper change**.

---

## 2. How SharedPreferences stores students

```text
SharedPreferences
├── "students"         →  '[{"id":1,"name":"Donia","age":20,"course":"flutter"}, ...]'
└── "students_next_id" →  4
```

Flow for **Create**:

1. UI bottom sheet → `provider.addStudent(...)`
2. Controller validates + builds `Student` (id still null)
3. Service reads JSON list → assigns next id → appends → `setString('students', jsonEncode(...))`
4. Provider reloads → `notifyListeners()` → UI rebuilds

Data **persists after killing the app** (still on-device key–value storage).

---

## 3. Project structure

```
lib/
├── main.dart                        # PrefsService → StudentService → Controller → Provider
├── models/
│   └── student.dart                 # Student + Course, toMap()/fromMap() for JSON
├── services/
│   ├── prefs_service.dart           # SharedPreferences.getInstance() wrapper
│   └── student_service.dart         # CRUD: JSON list in prefs
├── controllers/
│   └── student_controller.dart      # Validation + business logic
├── providers/
│   └── student_provider.dart        # State + search/filter + notifyListeners()
├── screens/
│   └── student_list_screen.dart     # Search, chips, swipe-delete, states
├── theme/
│   ├── app_theme.dart
│   └── course_style.dart
└── widgets/
    ├── student_form_sheet.dart      # Bottom-sheet: name, age+course row
    └── student_tile.dart

test/
├── widget_test.dart
├── student_controller_test.dart
├── student_provider_test.dart
└── student_service_prefs_test.dart  # Real SharedPreferences mock CRUD test

docs/
└── screenshots/
```

**Dependencies:** `shared_preferences`, `provider`.

---

## 4. File-by-file: what each storage file does

### `lib/main.dart`
```dart
StudentProvider(
  StudentController(StudentService(PrefsService())),
)..loadStudents()
```
Also calls `WidgetsFlutterBinding.ensureInitialized()` before prefs can be used.

### `lib/services/prefs_service.dart`
Lazily opens and caches `SharedPreferences.getInstance()`.

### `lib/services/student_service.dart`
| Method | What it does with prefs |
| ------ | ----------------------- |
| `insertStudent` | next id → append → `setString(studentsKey, json)` |
| `getStudents({course})` | `getString` → `jsonDecode` → optional course filter → sort by id DESC |
| `updateStudent` | find by id → replace → rewrite JSON |
| `deleteStudent` | remove by id → rewrite JSON |

### `lib/controllers/student_controller.dart`
Same as Week 15: validate name/age, build `Student`, call Service.

### `lib/providers/student_provider.dart`
Same as Week 15: list / loading / error / course filter / name search / `notifyListeners()`.

---

## 5. CRUD flow (SharedPreferences)

### CREATE
```
Tap + → bottom sheet → Add Student
  → Provider.addStudent → Controller validates
  → Service.insertStudent → prefs setString('students', [...])
  → loadStudents → UI shows new card
```

### READ
```
App start → loadStudents → Service.getStudents
  → prefs getString('students') → jsonDecode → List<Student>
```

### UPDATE / DELETE
Same UI as before; Service rewrites the JSON list after changing/removing one item.

---

## 6. UI experience (unchanged from W15)

- Material 3 light/dark themes
- Search by name, course filter chips, stats line
- Pull-to-refresh, swipe-to-delete, bottom-sheet form (Age number + Course same line)

---

## 7. Run & test

```bash
git checkout w16-s32-sharedpreferences-students-app
flutter pub get
flutter run
flutter analyze
flutter test
```

> SharedPreferences works on mobile, desktop, and web (unlike `sqflite` which is not for web).
