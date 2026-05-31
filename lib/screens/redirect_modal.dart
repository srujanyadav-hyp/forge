import 'package:flutter/material.dart';

import '../services/journal_repository.dart';
import '../services/preferences_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'journal_screen.dart';
import 'story_library_screen.dart';

/// Bottom sheet a user can open the moment they feel an urge.
/// Surfaces 4 deliberate alternatives chosen when they were calm.
class RedirectModal extends StatelessWidget {
  const RedirectModal({super.key, required this.journalRepo});

  final JournalRepository journalRepo;

  static Future<void> show(
    BuildContext context, {
    required JournalRepository journalRepo,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => RedirectModal(journalRepo: journalRepo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = PreferencesService.instance;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: AppColors.textMuted.withValues(alpha: 0.4),
                ),
              ),
            ),
            const Text(
              'The urge will pass.',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Most urges peak and fade within 5-15 minutes. '
              'Pick one of these instead — your sober self chose them.',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),

            _Action(
              icon: Icons.directions_walk_rounded,
              color: AppColors.success,
              label: prefs.activeBehavior1,
              sublabel: 'Active · do this now',
              onTap: () {
                Navigator.of(context).pop();
                _showAck(context, prefs.activeBehavior1);
              },
            ),
            const SizedBox(height: 10),
            _Action(
              icon: Icons.code_rounded,
              color: AppColors.info,
              label: prefs.activeBehavior2,
              sublabel: 'Active · do this now',
              onTap: () {
                Navigator.of(context).pop();
                _showAck(context, prefs.activeBehavior2);
              },
            ),
            const SizedBox(height: 10),
            _Action(
              icon: Icons.edit_note_rounded,
              color: AppColors.accent,
              label: 'Write a story',
              sublabel: 'Absorbing · what you said you love',
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => JournalScreen(repo: journalRepo),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            _Action(
              icon: Icons.menu_book_rounded,
              color: AppColors.warning,
              label: 'Read a story',
              sublabel: 'One short piece · then close the phone',
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const StoryLibraryScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.surface,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.phonelink_lock_rounded,
                    color: AppColors.warning.withValues(alpha: 0.9),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Strongest move: put this phone in another room.',
                      style: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.95),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAck(BuildContext context, String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.success.withValues(alpha: 0.18),
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$action — go.',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.color,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String sublabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.surface,
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.glowGradient(color),
                  boxShadow: AppShadows.glow(color, intensity: 0.35),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sublabel,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
