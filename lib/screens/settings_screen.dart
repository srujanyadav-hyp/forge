import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/preferences_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/neumorphic.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  final _prefs = PreferencesService.instance;
  late final TextEditingController _ab1;
  late final TextEditingController _ab2;

  PermissionStatus? _micStatus;
  PermissionStatus? _notifStatus;
  PermissionStatus? _batteryStatus;

  @override
  void initState() {
    super.initState();
    _ab1 = TextEditingController(text: _prefs.activeBehavior1);
    _ab2 = TextEditingController(text: _prefs.activeBehavior2);
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    _ab1.dispose();
    _ab2.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    final mic = await Permission.microphone.status;
    final notif = await Permission.notification.status;
    final battery = await Permission.ignoreBatteryOptimizations.status;
    if (!mounted) return;
    setState(() {
      _micStatus = mic;
      _notifStatus = notif;
      _batteryStatus = battery;
    });
  }

  Future<void> _saveTextFields() async {
    await _prefs.setActiveBehavior1(_ab1.text.trim().isEmpty
        ? 'Go out'
        : _ab1.text.trim());
    await _prefs.setActiveBehavior2(_ab2.text.trim().isEmpty
        ? 'Code without touching mobile'
        : _ab2.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon:
                  const Icon(Icons.check_rounded, color: AppColors.success),
              onPressed: () async {
                await _saveTextFields();
                if (!context.mounted) return;
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // ─── REDIRECT ACTIONS ─────────────────────────────────
          const _SectionLabel(
            icon: Icons.bolt_rounded,
            label: 'Redirect actions',
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'What the Redirect button offers when you tap it.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          NeumorphicInset(
            child: TextField(
              controller: _ab1,
              onChanged: (_) => _saveTextFields(),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                hintText: 'First active behavior',
                hintStyle: TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 10),
          NeumorphicInset(
            child: TextField(
              controller: _ab2,
              onChanged: (_) => _saveTextFields(),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                hintText: 'Second active behavior',
                hintStyle: TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 26),

          // ─── NIGHT-MODE HOUR ─────────────────────────────────
          const _SectionLabel(
            icon: Icons.bedtime_rounded,
            label: 'Night-mode hour',
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'After this hour, the Redirect button on the home screen '
              'grows large to remind you the urge usually peaks at night.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          NeumorphicSurface(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              children: [
                Text(
                  '${_prefs.bedtimeHour.toString().padLeft(2, '0')}:00',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Slider(
                    value: _prefs.bedtimeHour.toDouble(),
                    min: 18,
                    max: 23,
                    divisions: 5,
                    activeColor: AppColors.accent,
                    label: '${_prefs.bedtimeHour}:00',
                    onChanged: (v) async {
                      await _prefs.setBedtimeHour(v.round());
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          // ─── PERMISSIONS ─────────────────────────────────────
          const _SectionLabel(
            icon: Icons.verified_user_rounded,
            label: 'Permissions',
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'If any of these are off, the related feature won\'t work.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _PermissionRow(
            icon: Icons.notifications_active_rounded,
            label: 'Notifications',
            description: 'Reminders for tasks with a set time.',
            status: _notifStatus,
            onTap: () async {
              await Permission.notification.request();
              await _refreshPermissions();
            },
          ),
          const SizedBox(height: 8),
          _PermissionRow(
            icon: Icons.mic_rounded,
            label: 'Microphone',
            description: 'Voice notes in your life journal.',
            status: _micStatus,
            onTap: () async {
              await Permission.microphone.request();
              await _refreshPermissions();
            },
          ),
          const SizedBox(height: 26),

          // ─── BACKGROUND RELIABILITY ──────────────────────────
          const _SectionLabel(
            icon: Icons.battery_charging_full_rounded,
            label: 'Background reliability',
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Samsung restricts background tasks aggressively. Without this, '
              'tapping tasks in the home-screen widget may silently fail.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _PermissionRow(
            icon: Icons.bolt_outlined,
            label: 'Run in background',
            description: 'Lets the home-screen widget reach the app.',
            status: _batteryStatus,
            onTap: () async {
              if (_batteryStatus?.isGranted == true) {
                await openAppSettings();
              } else {
                await Permission.ignoreBatteryOptimizations.request();
              }
              await _refreshPermissions();
            },
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.label,
    required this.description,
    required this.status,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final PermissionStatus? status;
  final VoidCallback onTap;

  bool get _isGranted => status?.isGranted == true;
  bool get _isDenied =>
      status?.isDenied == true || status?.isPermanentlyDenied == true;

  Color get _statusColor {
    if (_isGranted) return AppColors.success;
    if (_isDenied) return AppColors.danger;
    return AppColors.warning;
  }

  String get _statusLabel {
    if (status == null) return 'Checking…';
    if (status!.isGranted) return 'Granted';
    if (status!.isPermanentlyDenied) return 'Blocked';
    if (status!.isDenied) return 'Off';
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: AppColors.surface,
            border: Border.all(
              color: _statusColor.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.glowGradient(_statusColor),
                  boxShadow: _isGranted
                      ? AppShadows.glow(_statusColor, intensity: 0.3)
                      : null,
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: _statusColor.withValues(alpha: 0.18),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
