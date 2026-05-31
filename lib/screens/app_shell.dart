import 'package:flutter/material.dart';

import '../services/journal_repository.dart';
import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/edge_add_button.dart';
import 'add_task_screen.dart';
import 'alarms_screen.dart';
import 'home_screen.dart';
import 'journal_screen.dart';
import 'life_screen.dart';
import 'stats_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repo,
    required this.journalRepo,
  });

  final TaskRepository repo;
  final JournalRepository journalRepo;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(repo: widget.repo, journalRepo: widget.journalRepo),
      JournalScreen(repo: widget.journalRepo),
      const AlarmsScreen(),
      StatsScreen(repo: widget.repo),
      const LifeScreen(),
    ];

    final isWakeTab = _index == 2;

    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _index, children: screens),
          // Side-tab stuck to the right wall. Hidden on tabs that already
          // have their own primary-create affordance (Journal FAB). On the
          // Wake tab it adds an alarm and uses the warm amber palette so the
          // affordance visually maps to its action.
          EdgeAddButtonAnchor(
            visible: _index != 1 && _index != 4,
            fractionFromTop: 0.52,
            color: isWakeTab ? AppColors.warning : AppColors.accent,
            onTap: () {
              if (isWakeTab) {
                AlarmsScreen.openNewEditor(context);
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddTaskScreen(repo: widget.repo),
                  ),
                );
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: _NavBar(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: AppColors.surfaceGradient,
            boxShadow: AppShadows.raised(intensity: 1.1),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: index == 0,
                onTap: () => onChanged(0),
              ),
              _NavItem(
                icon: Icons.auto_stories_rounded,
                label: 'My Life',
                selected: index == 1,
                onTap: () => onChanged(1),
              ),
              _NavItem(
                icon: Icons.alarm_rounded,
                label: 'Wake',
                selected: index == 2,
                onTap: () => onChanged(2),
              ),
              _NavItem(
                icon: Icons.insights_rounded,
                label: 'Stats',
                selected: index == 3,
                onTap: () => onChanged(3),
              ),
              _NavItem(
                icon: Icons.grid_view_rounded,
                label: 'Life',
                selected: index == 4,
                onTap: () => onChanged(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            padding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: selected
                  ? AppColors.glowGradient(AppColors.accent)
                  : null,
              boxShadow: selected
                  ? AppShadows.glow(AppColors.accent, intensity: 0.4)
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: selected ? Colors.white : AppColors.textSecondary,
                  size: 20,
                ),
                if (selected) ...[
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
