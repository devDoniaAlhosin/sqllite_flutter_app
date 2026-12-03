import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../providers/student_provider.dart';
import '../theme/app_theme.dart';
import '../theme/course_style.dart';
import '../widgets/student_form_sheet.dart';
import '../widgets/student_tile.dart';

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _confirmDelete(BuildContext context, Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Delete student?'),
        content: Text('Delete "${student.name}"? This cannot be undone.'),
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
      return true;
    }
    return false;
  }

  /// Opens the small add/edit popup from the bottom.
  void _openForm(BuildContext context, {Student? student}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StudentFormSheet(student: student),
    );
  }

  void _clearSearchAndFilters() {
    _searchController.clear();
    context.read<StudentProvider>().clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Students',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<StudentProvider>().loadStudents(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      context.read<StudentProvider>().setSearchQuery(v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by name...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon:
                        context.watch<StudentProvider>().searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: _clearSearchAndFilters,
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _CourseFilterBar(),
                _StatsLine(),
              ],
            ),
          ),
          Expanded(
            child: Consumer<StudentProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && provider.students.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null && provider.students.isEmpty) {
                  return _MessageState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Something went wrong',
                    message: provider.error!,
                    actionLabel: 'Retry',
                    onAction: provider.loadStudents,
                  );
                }
                final students = provider.filteredStudents;
                if (students.isEmpty) {
                  if (provider.hasActiveFilters) {
                    return _MessageState(
                      icon: Icons.search_off_outlined,
                      title: 'No results found',
                      message: 'Try a different name or course filter.',
                      actionLabel: 'Clear filters',
                      onAction: _clearSearchAndFilters,
                    );
                  }
                  return _MessageState(
                    icon: Icons.school_outlined,
                    title: 'No students yet',
                    message: 'Add your first student to get started.',
                    actionLabel: 'Add Student',
                    onAction: () => _openForm(context),
                  );
                }
                return RefreshIndicator(
                  onRefresh: provider.loadStudents,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(
                      top: AppSpacing.sm,
                      bottom: 88,
                    ),
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students[index];
                      return Dismissible(
                        key: ValueKey(student.id ?? 'new-$index'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: AppSpacing.lg),
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                        confirmDismiss: (_) => _confirmDelete(context, student),
                        child: StudentTile(
                          student: student,
                          onTap: () => _openForm(context, student: student),
                          onDelete: () => _confirmDelete(context, student),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Student'),
      ),
    );
  }
}

class _StatsLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final shown = provider.filteredStudents.length;
    final total = provider.students.length;
    final filter = provider.selectedCourse?.label ?? 'All courses';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            Icons.people_outline,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            shown == total
                ? '$total students • $filter'
                : 'Showing $shown of $total • $filter',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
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
      child: Row(
        children: [
          ChoiceChip(
            avatar: const Icon(Icons.all_inclusive, size: 16),
            label: const Text('All'),
            selected: selected == null,
            onSelected: (_) =>
                context.read<StudentProvider>().setCourseFilter(null),
          ),
          const SizedBox(width: AppSpacing.sm),
          ...Course.values.map(
            (course) => Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                avatar: Icon(course.icon, size: 16, color: course.color),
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

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.arrow_forward),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
