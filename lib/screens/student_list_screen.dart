import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../providers/student_provider.dart';
import '../widgets/student_form_screen.dart';
import '../widgets/student_tile.dart';

class StudentListScreen extends StatelessWidget {
  const StudentListScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text('Delete "${student.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && student.id != null && context.mounted) {
      await context.read<StudentProvider>().deleteStudent(student.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Students'), centerTitle: true),
      body: Column(
        children: [
          _CourseFilterBar(),
          const Divider(height: 1),
          Expanded(
            child: Consumer<StudentProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  );
                }
                if (provider.students.isEmpty) {
                  return const Center(
                    child: Text('No students yet.\nTap + to add one.'),
                  );
                }
                return ListView.separated(
                  itemCount: provider.students.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final student = provider.students[index];
                    return StudentTile(
                      student: student,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => StudentFormScreen(student: student),
                        ),
                      ),
                      onDelete: () => _confirmDelete(context, student),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StudentFormScreen()),
        ),
        tooltip: 'Add Student',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _CourseFilterBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selected = context.watch<StudentProvider>().selectedCourse;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: selected == null,
            onSelected: (_) =>
                context.read<StudentProvider>().setCourseFilter(null),
          ),
          const SizedBox(width: 8),
          ...Course.values.map(
            (course) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(course.label),
                selected: selected == course,
                onSelected: (_) =>
                    context.read<StudentProvider>().setCourseFilter(course),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
