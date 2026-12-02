import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/student_controller.dart';
import 'providers/student_provider.dart';
import 'screens/student_list_screen.dart';
import 'services/database_service.dart';
import 'services/student_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StudentProvider(
        StudentController(StudentService(DatabaseService())),
      )..loadStudents(),
      child: MaterialApp(
        title: 'Students',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const StudentListScreen(),
      ),
    );
  }
}
