import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/student_controller.dart';
import 'providers/student_provider.dart';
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
    return ChangeNotifierProvider(
      create: (_) => StudentProvider(
        StudentController(StudentService(PrefsService())),
      )..loadStudents(),
      child: MaterialApp(
        title: 'Students (SharedPreferences)',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const StudentListScreen(),
      ),
    );
  }
}
