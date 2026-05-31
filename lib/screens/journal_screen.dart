import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/journal_entry.dart';
import '../services/hive_service.dart';
import '../services/journal_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/glow_button.dart';
import '../widgets/neumorphic.dart';
import 'journal_editor_screen.dart';

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key, required this.repo});

  final JournalRepository repo;

  void _openEditor(BuildContext context, [JournalEntry? entry]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JournalEditorScreen(repo: repo, existing: entry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('My Life')),
      body: ValueListenableBuilder(
        valueListenable: HiveService.journals.listenable(),
        builder: (context, _, _) {
          final entries = repo.entries;
          if (entries.isEmpty) {
            return _Empty(onStart: () => _openEditor(context));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            itemCount: entries.length,
            itemBuilder: (context, i) {
              final e = entries[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EntryCard(
                  entry: e,
                  onTap: () => _openEditor(context, e),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: GlowFab(onTap: () => _openEditor(context)),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.onTap});

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = entry.body.trim();
    final shortPreview = preview.length > 140
        ? '${preview.substring(0, 140).trimRight()}…'
        : preview;
    return NeumorphicSurface(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.title.trim().isEmpty
                      ? _fallbackTitle(entry)
                      : entry.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (entry.hasAudio) ...[
                Icon(Icons.mic_rounded,
                    color: AppColors.warning, size: 14),
                const SizedBox(width: 4),
                Text(
                  _formatMs(entry.audioDurationMs),
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (entry.wordCount > 0)
                Text(
                  '${entry.wordCount} words',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (shortPreview.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              shortPreview,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ] else if (entry.hasAudio) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.graphic_eq_rounded,
                    size: 14,
                    color: AppColors.warning.withValues(alpha: 0.8)),
                const SizedBox(width: 6),
                const Text(
                  'Voice note',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(
            _formatDate(entry.updatedAt),
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _fallbackTitle(JournalEntry e) {
    final d = e.createdAt;
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday',
        'Friday', 'Saturday', 'Sunday'];
    return days[d.weekday - 1];
  }

  String _formatMs(int ms) {
    final s = (ms / 1000).round();
    final mm = (s ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  String _formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_stories_rounded,
              size: 56,
              color: AppColors.accent.withValues(alpha: 0.8)),
          const SizedBox(height: 18),
          const Text(
            'My Life Stories',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'A private place for the days as they actually were. '
            'Write what excited you. What you did. What you noticed. '
            'Or just hit record and talk — your voice is the easiest pen there is.',
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.9),
              fontSize: 14,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 22),
          GlowButton(
            onTap: onStart,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_rounded),
                SizedBox(width: 8),
                Text('Start today\'s entry'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
