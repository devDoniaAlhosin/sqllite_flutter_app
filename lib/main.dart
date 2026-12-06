import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/student/student_bloc.dart';
import 'bloc/student/student_event.dart';
import 'controllers/student_controller.dart';
import 'screens/student_list_screen.dart';
import 'services/prefs_service.dart';
import 'services/student_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentBloc(
        StudentController(StudentService(PrefsService())),
      )..add(const LoadStudents()),
      child: MaterialApp(
        title: 'Students (SharedPreferences + BLoC)',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const StudentListScreen(),
      ),
    );
  }
}
