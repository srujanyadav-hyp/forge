import 'package:flutter/material.dart';

/// Lookup table from a Task's stored `iconCode` back to the canonical
/// const [IconData] that the user picked.
///
/// Why this exists:
///   Flutter's release-mode icon tree-shaker bails out if it sees any
///   `IconData(someInt, ...)` constructor call with a non-constant argument
///   — which is exactly what we used to do when rendering tasks. By going
///   through this map, the only [IconData] expressions in the codebase are
///   the const `Icons.xxx_rounded` literals here, which the tree-shaker
///   can analyse and keep in the bundled font.
///
///   This list MUST stay in sync with the icon picker in
///   [AddTaskScreen._icons]. If you add an icon there, add it here.
final Map<int, IconData> _taskIconByCodePoint = {
  // Work
  Icons.work_outline_rounded.codePoint: Icons.work_outline_rounded,
  Icons.code_rounded.codePoint: Icons.code_rounded,
  Icons.computer_rounded.codePoint: Icons.computer_rounded,
  Icons.event_note_rounded.codePoint: Icons.event_note_rounded,
  Icons.assignment_rounded.codePoint: Icons.assignment_rounded,

  // Health
  Icons.fitness_center_rounded.codePoint: Icons.fitness_center_rounded,
  Icons.directions_run_rounded.codePoint: Icons.directions_run_rounded,
  Icons.self_improvement_rounded.codePoint: Icons.self_improvement_rounded,
  Icons.restaurant_rounded.codePoint: Icons.restaurant_rounded,
  Icons.water_drop_rounded.codePoint: Icons.water_drop_rounded,
  Icons.bedtime_rounded.codePoint: Icons.bedtime_rounded,

  // Learning
  Icons.menu_book_rounded.codePoint: Icons.menu_book_rounded,
  Icons.school_rounded.codePoint: Icons.school_rounded,
  Icons.psychology_rounded.codePoint: Icons.psychology_rounded,
  Icons.language_rounded.codePoint: Icons.language_rounded,
  Icons.science_rounded.codePoint: Icons.science_rounded,

  // Personal
  Icons.checklist_rounded.codePoint: Icons.checklist_rounded,
  Icons.home_rounded.codePoint: Icons.home_rounded,
  Icons.shopping_bag_rounded.codePoint: Icons.shopping_bag_rounded,
  Icons.cleaning_services_rounded.codePoint: Icons.cleaning_services_rounded,

  // Finance
  Icons.savings_rounded.codePoint: Icons.savings_rounded,
  Icons.attach_money_rounded.codePoint: Icons.attach_money_rounded,
  Icons.account_balance_rounded.codePoint: Icons.account_balance_rounded,
  Icons.trending_up_rounded.codePoint: Icons.trending_up_rounded,

  // Creative
  Icons.brush_rounded.codePoint: Icons.brush_rounded,
  Icons.music_note_rounded.codePoint: Icons.music_note_rounded,
  Icons.camera_alt_rounded.codePoint: Icons.camera_alt_rounded,
  Icons.edit_note_rounded.codePoint: Icons.edit_note_rounded,

  // Social
  Icons.people_alt_rounded.codePoint: Icons.people_alt_rounded,
  Icons.favorite_rounded.codePoint: Icons.favorite_rounded,
  Icons.celebration_rounded.codePoint: Icons.celebration_rounded,
  Icons.coffee_rounded.codePoint: Icons.coffee_rounded,
};

/// Returns the canonical const [IconData] for a stored task `iconCode`,
/// or a neutral fallback if the code is unknown (e.g. a legacy task whose
/// icon was removed from the curated set).
IconData taskIconFor(int codePoint) =>
    _taskIconByCodePoint[codePoint] ?? Icons.radio_button_unchecked_rounded;
