import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/student/student_bloc.dart';
import '../bloc/student/student_event.dart';
import '../bloc/student/student_state.dart';
import '../models/student.dart';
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
      context.read<StudentBloc>().add(DeleteStudent(student.id!));
      return true;
    }
    return false;
  }

  /// Opens the small add/edit popup from the bottom.
  /// Passes the existing [StudentBloc] into the sheet route.
  void _openForm(BuildContext context, {Student? student}) {
    final bloc = context.read<StudentBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: StudentFormSheet(student: student),
      ),
    );
  }

  void _clearSearchAndFilters() {
    _searchController.clear();
    context.read<StudentBloc>().add(const ClearFilters());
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
            onPressed: () =>
                context.read<StudentBloc>().add(const LoadStudents()),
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
                BlocBuilder<StudentBloc, StudentState>(
                  buildWhen: (prev, next) =>
                      prev.searchQuery != next.searchQuery,
                  builder: (context, state) {
                    return TextField(
                      controller: _searchController,
                      onChanged: (v) => context
                          .read<StudentBloc>()
                          .add(SetSearchQuery(v)),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search by name...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: state.searchQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close),
                                onPressed: _clearSearchAndFilters,
                              ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                const _CourseFilterBar(),
                const _StatsLine(),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<StudentBloc, StudentState>(
              builder: (context, state) {
                if (state.isLoading && state.students.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.error != null && state.students.isEmpty) {
                  return _MessageState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Something went wrong',
                    message: state.error!,
                    actionLabel: 'Retry',
                    onAction: () => context
                        .read<StudentBloc>()
                        .add(const LoadStudents()),
                  );
                }
                final students = state.filteredStudents;
                if (students.isEmpty) {
                  if (state.hasActiveFilters) {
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
                  onRefresh: () async {
                    context.read<StudentBloc>().add(const LoadStudents());
                    await context.read<StudentBloc>().stream.firstWhere(
                          (s) => !s.isLoading,
                        );
                  },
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
  const _StatsLine();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudentBloc, StudentState>(
      builder: (context, state) {
        final shown = state.filteredStudents.length;
        final total = state.students.length;
        final filter = state.selectedCourse?.label ?? 'All courses';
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
      },
    );
  }
}

class _CourseFilterBar extends StatelessWidget {
  const _CourseFilterBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudentBloc, StudentState>(
      buildWhen: (prev, next) => prev.selectedCourse != next.selectedCourse,
      builder: (context, state) {
        final selected = state.selectedCourse;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.all_inclusive, size: 16),
                label: const Text('All'),
                selected: selected == null,
                onSelected: (_) => context
                    .read<StudentBloc>()
                    .add(const SetCourseFilter(null)),
              ),
              const SizedBox(width: AppSpacing.sm),
              ...Course.values.map(
                (course) => Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    avatar: Icon(course.icon, size: 16, color: course.color),
                    label: Text(course.label),
                    selected: selected == course,
                    onSelected: (_) => context
                        .read<StudentBloc>()
                        .add(SetCourseFilter(course)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
