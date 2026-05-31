import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/preferences_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/life_grid.dart';

/// The Memento-Mori "life in weeks" screen. Deliberately minimal — single
/// hero visual (the grid), a thin stat line above, a quiet caption below.
/// No tabs, no extra cards, no settings inline. The grid is the message.
class LifeScreen extends StatefulWidget {
  const LifeScreen({super.key});

  @override
  State<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends State<LifeScreen> {
  final _prefs = PreferencesService.instance;

  @override
  void initState() {
    super.initState();
    _prefs.addListener(_onPrefsChanged);
  }

  @override
  void dispose() {
    _prefs.removeListener(_onPrefsChanged);
    super.dispose();
  }

  void _onPrefsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final initial = _prefs.birthDate ??
        DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'When were you born?',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accent,
            onPrimary: Colors.white,
            surface: AppColors.surfaceHigh,
            onSurface: AppColors.textPrimary,
          ),
          dialogTheme:
              const DialogThemeData(backgroundColor: AppColors.surfaceHigh),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      await _prefs.setBirthDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Life'),
        actions: [
          if (_prefs.birthDate != null)
            IconButton(
              tooltip: 'Edit birth date',
              icon: const Icon(Icons.edit_calendar_rounded,
                  color: AppColors.textSecondary),
              onPressed: _pickBirthDate,
            ),
        ],
      ),
      body: _prefs.birthDate == null
          ? _OnboardingCard(onTap: _pickBirthDate)
          : _LifeBody(prefs: _prefs),
    );
  }
}

class _LifeBody extends StatelessWidget {
  const _LifeBody({required this.prefs});

  final PreferencesService prefs;

  @override
  Widget build(BuildContext context) {
    final lived = prefs.weeksLived;
    final total = prefs.weeksTotal;
    final remaining = prefs.weeksRemaining;
    final pctLived = total == 0 ? 0.0 : lived / total;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Stat line ─────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _fmt(lived),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'weeks lived',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${_fmt(remaining)} ahead  ·  ${(pctLived * 100).toStringAsFixed(1)}% of ${prefs.lifeYears} yrs',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 20),

            // ─── The grid ──────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: LifeGrid(
                  weeksLived: lived,
                  totalWeeks: total,
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ─── Memento mori caption ─────────────────────────
            Center(
              child: Text(
                'memento mori  ·  remember why you forge',
                style: TextStyle(
                  color: AppColors.textMuted.withValues(alpha: 0.85),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(int n) => NumberFormat.decimalPattern().format(n);
}

class _OnboardingCard extends StatelessWidget {
  const _OnboardingCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.glowGradient(AppColors.accent),
                boxShadow: AppShadows.glow(AppColors.accent, intensity: 0.6),
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your life, in weeks',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Set your birth date. Every dot becomes one week of your '
              'life. The bright one is right now.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.9),
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 22, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.calendar_today_rounded),
              label: const Text(
                'Set birth date',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
