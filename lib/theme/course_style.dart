import 'package:flutter/material.dart';

import '../models/student.dart';

/// Visual identity of each [Course] (icon + color) for the UI.
///
/// The model stays pure Dart; all Flutter styling lives here.
/// To add a course in the future: add the enum value in the model and
/// one entry in this map — every picker, chip, avatar and badge follows.
extension CourseStyle on Course {
  IconData get icon => switch (this) {
    Course.flutter => Icons.flutter_dash,
    Course.android => Icons.android,
    Course.ios => Icons.apple,
    Course.web => Icons.language,
    Course.backend => Icons.dns_outlined,
  };

  Color get color => switch (this) {
    Course.flutter => const Color(0xFF02569B),
    Course.android => const Color(0xFF3DDC84),
    Course.ios => const Color(0xFF555555),
    Course.web => const Color(0xFFF57C00),
    Course.backend => const Color(0xFF6A1B9A),
  };

  /// Soft background tint for badges/avatars, readable in light & dark.
  Color softColor(BuildContext context) => color.withValues(
    alpha: Theme.of(context).brightness == Brightness.dark ? 0.28 : 0.12,
  );
}
