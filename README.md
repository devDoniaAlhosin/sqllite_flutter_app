# SharedPreferences Student App — Flutter, Provider & shared_preferences

> ## Assignment — Week 16 · Session 32
>
> | Item | Details |
> | ---- | ------- |
> | **Week** | Week 16 |
> | **Session** | Session 32 |
> | **Branch** | `w16-s32-sharedpreferences-students-app` |
> | **Assignment** | Same Students CRUD UI as Week 15, but store data with **SharedPreferences** (JSON) instead of SQLite — layers stay **UI → Provider → Controller → Service → PrefsService → SharedPreferences** |
> | **Student fields** | `id`, `name`, `age`, `course` |
> | **Course enum** | `flutter`, `android`, `ios`, `web`, `backend` |
> | **Packages** | `shared_preferences`, `provider` |
>
> Previous lecture ([Week 15 · Session 30 on `main`](https://github.com/devDoniaAlhosin/sqllite_flutter_app)) used **SQLite (`sqflite`)**. This branch swaps **only the storage layer** — UI, Provider, Controller, and Model stay the same shape.

A Flutter app that stores **students** locally in **SharedPreferences** as one
JSON string and applies full **CRUD** (Create, Read, Update, Delete), using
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
changed. Captured from the Android emulator. Files live in
[`docs/screenshots/`](docs/screenshots/):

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
4. **Students list** — cards with course-colored avatars and age/course badges.
5. **Course filter** — Android chip selected, only matching students shown.
6. **Edit popup** — same bottom sheet pre-filled, with "Save Changes".
7. **Delete confirmation** — dialog asks before deleting a student.

---

## 1. Architecture

The project follows a layered architecture. Each layer has **one job** and
only talks to the layer directly below it:

```mermaid
flowchart TD
    View["VIEW — Screens & Widgets<br/>student_list_screen.dart<br/>student_form_sheet.dart<br/>student_tile.dart"]
    Provider["PROVIDER — StudentProvider<br/>providers/student_provider.dart<br/>state + notifyListeners"]
    Controller["CONTROLLER — StudentController<br/>controllers/student_controller.dart<br/>validation + business logic"]
    Service["SERVICE / REPOSITORY — StudentService<br/>services/student_service.dart<br/>CRUD on JSON list"]
    PrefsHelper["PREFS HELPER — PrefsService<br/>services/prefs_service.dart"]
    Model["MODEL — Student + Course<br/>models/student.dart"]
    SP[("SharedPreferences<br/>key: students → JSON list<br/>key: students_next_id → int")]

    View -->|"context.read / watch<br/>addStudent(), loadStudents()..."| Provider
    Provider -->|"getStudents(), addStudent()..."| Controller
    Controller -->|"insertStudent(), getStudents()..."| Service
    Service -->|"await _prefsService.prefs"| PrefsHelper
    PrefsHelper -->|"getString / setString<br/>getInt / setInt"| SP
    Model -.->|"Student objects flow up & down"| Controller
    Model -.->|"toMap() / fromMap() + jsonEncode / jsonDecode"| Service
```

### How this maps to MVC / familiar names

| Classic name | In this project | File(s) |
| ------------ | --------------- | ------- |
| **View** | Screens & widgets (UI only, no logic) | `lib/screens/`, `lib/widgets/` |
| **Provider (state)** | `StudentProvider` (`ChangeNotifier`) — holds state (`students`, `isLoading`, `error`, `selectedCourse`), calls the Controller, then `notifyListeners()` | `lib/providers/student_provider.dart` |
| **Controller** | `StudentController` — business logic: validates input (name/age), builds/edits `Student` objects, decides which Service call to make. Plain Dart, no `notifyListeners()`, no prefs keys | `lib/controllers/student_controller.dart` |
| **Service / Repository** | `StudentService` — CRUD on the JSON list in SharedPreferences | `lib/services/student_service.dart` |
| **Prefs helper** | `PrefsService` — opens `SharedPreferences.getInstance()` once and caches it | `lib/services/prefs_service.dart` |
| **Model** | `Student` class + `Course` enum | `lib/models/student.dart` |

> **Controller vs Provider:** the Controller decides *what should happen*
> (is this input valid? which operation? what `Student` gets saved?), the
> Provider decides *what the screen shows* (list, spinner, error) and
> notifies the UI when it changes.

### The golden rule (who calls what)

```
UI  ──calls──▶  Provider  ──calls──▶  Controller  ──calls──▶  StudentService  ──calls──▶  PrefsService  ──calls──▶  SharedPreferences
UI  ◀─rebuilds when notifyListeners() fires─  Provider  ◀──returns List<Student>──  Controller  ◀──  Service
```

- **UI never** imports `shared_preferences` and never touches prefs keys.
- **Provider never** reads/writes prefs and holds no business rules — it only
  calls `StudentController` and updates state.
- **Controller never** calls `notifyListeners()` and never touches prefs — it
  validates input, builds `Student` objects, and calls `StudentService`.
- **Service never** calls `notifyListeners()` and knows nothing about Flutter
  widgets — it owns keys, JSON encode/decode, and CRUD.
- **PrefsService never** contains student business logic — it only opens and
  returns the `SharedPreferences` instance.
- **Model never** imports Flutter or `shared_preferences` — it is pure Dart.

### SharedPreferences vs SQLite (Week 15)

| | **This branch (W16 S32)** | **`main` (W15 S30)** |
| - | ------------------------- | -------------------- |
| Package | `shared_preferences` | `sqflite` + `path` |
| Storage | Key–value (one JSON string for all students) | SQL table `students` |
| Helper | `PrefsService` | `DatabaseService` |
| IDs | `students_next_id` counter | `AUTOINCREMENT` |
| Filter by course | Read list → filter in Dart | `WHERE course = ?` |
| Best for | Small settings / small lists | Larger structured data / queries |
| Platforms | Mobile, desktop, **and web** | Mobile / desktop (not web) |

Same UI, Provider, Controller, and Model — **only the Service + helper change**.

---

## 2. Inside the Provider, Controller and Service — what each one does

The three middle layers are the heart of the app. They look similar (all
have `add / get / update / delete` methods) but they do **completely
different jobs**:

- **Provider = state.** It owns what the screen shows right now
  (`students`, `isLoading`, `error`, `selectedCourse`) and tells the UI
  *"something changed, rebuild"* via `notifyListeners()`. It contains **no
  business rules** and **no SharedPreferences keys**.
- **Controller = business logic.** It receives operations from the Provider,
  validates them (name not empty, age 1–120), builds/edits the `Student`
  object, and decides which Service call to make. Plain Dart — **no
  `notifyListeners()`, no prefs**.
- **Service = data work.** It owns *how* students are saved and loaded. It
  converts `Student` ⇄ JSON (`toMap()` / `fromMap()` + `jsonEncode` /
  `jsonDecode`) and reads/writes SharedPreferences. It contains **no Flutter
  state** and never calls `notifyListeners()`.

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
        Convert["Convert:<br/>Student.toMap + jsonEncode going in<br/>jsonDecode + Student.fromMap coming out"]
        StudentSvc --- Convert
    end

    subgraph Prefs_Layer ["Prefs Layer — SharedPreferences"]
        PrefsSvc["PrefsService<br/>getInstance once, cache"]
        SP[("SharedPreferences<br/>students JSON<br/>students_next_id")]
        PrefsSvc --- SP
    end

    ListScreen -->|"watch: rebuild on change"| Provider
    FormScreen -->|"read: addStudent / updateStudent"| Provider
    ListScreen -->|"read: deleteStudent / setCourseFilter"| Provider
    Provider -->|"await operations<br/>NO logic, NO prefs here"| Controller
    Controller -->|"validated Student / id<br/>insertStudent, getStudents..."| StudentSvc
    StudentSvc -->|"await _prefsService.prefs<br/>then getString/setString"| PrefsSvc
    StudentSvc -.->|"returns List of Student / id"| Controller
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
    participant Prefs as PrefsService
    participant SP as SharedPreferences

    User->>UI: Fill form, tap Add Student
    UI->>P: context.read.addStudent(name, age, course)
    P->>C: addStudent(name, age, course)
    Note over C: Validate name/age<br/>Build the Student object
    C->>S: insertStudent(Student)
    Note over S: next id from students_next_id<br/>append to list<br/>jsonEncode(list)
    S->>Prefs: await prefs
    Prefs-->>S: SharedPreferences instance
    S->>SP: setInt(students_next_id)<br/>setString(students, json)
    SP-->>S: saved
    S-->>C: new id
    C-->>P: done
    P->>C: getStudents() to reload
    C->>S: getStudents()
    S->>SP: getString(students)
    SP-->>S: JSON string
    Note over S: jsonDecode → List<br/>Student.fromMap each item
    S-->>C: List of Student
    C-->>P: List of Student
    Note over P: _students = list<br/>_isLoading = false
    P-->>UI: notifyListeners()
    UI-->>User: List rebuilds, new student visible
```

### Side-by-side comparison

| Question | **Provider** (`StudentProvider`) | **Controller** (`StudentController`) | **Service** (`StudentService` + `PrefsService`) |
| -------- | -------------------------------- | ------------------------------------ | ------------------------------------------------ |
| Role | **State** — what the screen shows | **Controller** — business logic / rules | **Repository** — talks to SharedPreferences |
| Has Flutter? | Yes — `ChangeNotifier`, `notifyListeners()` | No — plain Dart class | No UI/state — only prefs + JSON data work |
| Has SharedPreferences? | **Never** | **Never** | **Yes** — `getString` / `setString` / `getInt` / `setInt` |
| Validates input? | No | **Yes** — name not empty, age 1–120, trim, keep `id` on edit | No |
| Methods | `loadStudents()`, `addStudent()`, `updateStudent()`, `deleteStudent()`, `setCourseFilter()` | `getStudents()`, `addStudent()`, `updateStudent()`, `deleteStudent()` | `insertStudent()`, `getStudents()`, `updateStudent()`, `deleteStudent()`, `prefs` getter |
| Returns to caller | Nothing — updates state + `notifyListeners()` | Values / throws `ArgumentError` on bad input | Values — `int` (new id / rows affected), `List<Student>` |
| On error | Catches it → sets `_error`, UI shows message | Throws validation errors up | Throws prefs/JSON errors up |
| Created in | `main.dart` via `ChangeNotifierProvider` | `main.dart`, injected into the Provider | `main.dart`, injected into the Controller |

**One-line summary:**
> UI asks the **Provider** → Provider asks the **Controller** → Controller
> validates and asks the **Service** → Service asks **PrefsService** for
> SharedPreferences → JSON is read/written → result flows back → Provider
> calls `notifyListeners()` → UI rebuilds.

---

## 3. How SharedPreferences stores students

```text
SharedPreferences
├── "students"         →  '[{"id":1,"name":"Donia","age":20,"course":"flutter"}, ...]'
└── "students_next_id" →  4
```

| Key | Type | Purpose |
| --- | ---- | ------- |
| `students` | `String` (JSON array) | The whole student list in one value |
| `students_next_id` | `int` | Next free id (like AUTOINCREMENT) |

Why one JSON string?
- SharedPreferences is **key–value**, not a table.
- For a small list, reading/writing the whole array is simple and clear for the lecture.
- Larger/query-heavy data still belongs in SQLite (Week 15).

Data **persists after killing the app** — it is still on-device local storage.

---

## 4. Project structure

```
lib/
├── main.dart                        # PrefsService → StudentService → Controller → Provider
├── models/
│   └── student.dart                 # Student + Course, toMap()/fromMap() for JSON
├── services/
│   ├── prefs_service.dart           # Prefs helper: SharedPreferences.getInstance()
│   └── student_service.dart         # CRUD: JSON list in prefs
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
    ├── student_form_sheet.dart      # Bottom-sheet popup: name, age+course row
    └── student_tile.dart            # Card row: avatar, age/course badges, delete

test/
├── widget_test.dart                 # Smoke test + Student toMap/fromMap round-trip
├── student_controller_test.dart     # Controller validation tests (fake service)
├── student_provider_test.dart       # Provider search/filter tests (fake service)
└── student_service_prefs_test.dart  # Real SharedPreferences mock CRUD test

docs/
└── screenshots/                     # App screenshots used in this README (01–07)
```

**Dependencies** (`pubspec.yaml`): `shared_preferences` (local key–value storage),
`provider` (state management).

---

## 5. File-by-file: what each file does and calls

### `lib/main.dart` — wiring / dependency injection
Builds the object graph once at startup and immediately loads the data:

```dart
WidgetsFlutterBinding.ensureInitialized(); // required before SharedPreferences

ChangeNotifierProvider(
  create: (_) => StudentProvider(
    StudentController(StudentService(PrefsService())),
  )..loadStudents(),
  child: MaterialApp(home: StudentListScreen()),
)
```

Reading inside-out: `PrefsService` → injected into `StudentService` →
injected into `StudentController` → injected into `StudentProvider` →
provided to the whole widget tree.
`..loadStudents()` runs the first **Read** as soon as the app starts.

### `lib/models/student.dart` — Model
- `enum Course { flutter, android, ios, web, backend }` with a `label`
  extension (`Course.flutter.label == 'Flutter'`) for display, and
  `CourseX.fromName()` to parse stored text safely (unknown value → `flutter`).
- `Student.toMap()` — converts a student to a JSON-ready map:
  `{'id': id, 'name': name, 'age': age, 'course': course.name}`.
- `Student.fromMap()` — converts a decoded map back to a `Student`
  (`'flutter'` → `Course.flutter`).
- `copyWith()` — used by the Controller to edit fields while keeping the `id`.

### `lib/services/prefs_service.dart` — Prefs helper
- The **only** place that calls `SharedPreferences.getInstance()`.
- Lazily opens prefs once and caches the instance in `_prefs`.
- Higher layers ask for `await prefsService.prefs` — they never call
  `getInstance()` themselves.

### `lib/services/student_service.dart` — CRUD service
Receives a `PrefsService` in its constructor. Owns the keys
`students` and `students_next_id`. Every write rewrites the whole JSON list:

| Method | What it does with prefs | Returns |
| ------ | ----------------------- | ------- |
| `insertStudent(Student)` | next id → append → `setString(students, jsonEncode(...))` | new `id` |
| `getStudents({Course? course})` | `getString` → `jsonDecode` → optional course filter → sort by id DESC | `List<Student>` |
| `updateStudent(Student)` | find by id → replace → rewrite JSON | `1` if updated, else `0` |
| `deleteStudent(int id)` | remove by id → rewrite JSON | `1` if deleted, else `0` |

Raw JSON / maps never leave this file — callers only see `Student` objects.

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
**Controller** (never the Service or prefs directly):

```dart
List<Student> _students;   // the list shown on screen
bool _isLoading;           // spinner on/off
String? _error;            // error message, if any
Course? _selectedCourse;   // active filter (null = All)
```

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
- **Watch vs read:** `context.watch` in the filter bar vs `context.read`
  inside button callbacks.
- Tap tile → edit bottom sheet; delete icon → confirm → `deleteStudent`.
- Filter chips → `setCourseFilter`; FAB → add bottom sheet.

### `lib/widgets/student_form_sheet.dart` — View (add/edit popup)
Small modal **bottom sheet**. One sheet for add and edit
(`student == null` → add). Layout: full-width **Name**, then **Age + Course
on the same line**. On Save it calls `provider.addStudent` or
`provider.updateStudent`, then pops.

### `lib/widgets/student_tile.dart` — View (one row)
Pure presentation: avatar, name, age/course badges, delete button.
Receives `onTap` / `onDelete` callbacks — calls nothing itself.

---

## 6. How each CRUD operation flows (end to end)

### CREATE — add a student
```
Tap "+" (list screen)
  → Bottom sheet → fill name, age + Course → tap "Add Student"
  → context.read<StudentProvider>().addStudent(name, age, course)
  → StudentController.addStudent(...) validates + builds Student(...)  // id still null
  → StudentService.insertStudent(student)
  → prefs: next id from students_next_id
  → student.toMap() → append to list → setString('students', jsonEncode(...))
  → Provider loadStudents() → notifyListeners()
  → List screen shows the new student
```

### READ — load / show students
```
App start: main.dart runs StudentProvider(...)..loadStudents()
  → Provider: _isLoading = true → notifyListeners()   (UI shows spinner)
  → StudentController.getStudents(course: _selectedCourse)
  → StudentService.getStudents(...)
  → prefs.getString('students') → jsonDecode → List<Student>
  → optional course filter in Dart
  → Provider: _students = result, _isLoading = false → notifyListeners()
  → UI rebuilds with the list
```

### UPDATE — edit a student
```
Tap a StudentTile
  → Bottom sheet pre-filled → "Save Changes"
  → provider.updateStudent(student, name: ..., age: ..., course: ...)
  → Controller validates + student.copyWith(...)  // same id
  → Service finds id in JSON list, replaces item, setString again
  → Provider reloads → UI shows updated row
```

### DELETE — remove a student
```
Tap delete icon → Confirm dialog
  → provider.deleteStudent(id)
  → Service removes that id from the list → setString again
  → Provider reloads → row disappears
```

Because every write is followed by `loadStudents()`, SharedPreferences is the
**single source of truth**, and data **persists after killing/restarting the app**.

---

## 7. UI, experience & future expansion

**Experience features**

- Material 3 light **and** dark themes (`ThemeMode.system`).
- Live **search by name**, course filter chips, stats line, pull-to-refresh,
  swipe-to-delete, loading / error / empty / no-results states.
- Add/edit is a small **bottom-sheet popup** with Age (number-only) and
  Course side-by-side.

**How to expand later (by design)**

| Want to add... | Change only... |
| -------------- | -------------- |
| A new course | One value in `Course` enum + icon/color in `course_style.dart` |
| A new student field (e.g. `email`) | `Student` model + form field; Service JSON map grows automatically |
| Persist last course filter | Extra prefs key in `StudentService` / Provider |
| Switch back to SQLite | New Service + helper with the same CRUD methods — Controller/Provider/UI stay |
| New screens | Read state via `context.watch<StudentProvider>()` |

---

## 8. Run & test

```bash
git checkout w16-s32-sharedpreferences-students-app
flutter pub get
flutter run
flutter analyze
flutter test
```

> SharedPreferences works on **mobile, desktop, and web** (unlike `sqflite`,
> which is not for web).
