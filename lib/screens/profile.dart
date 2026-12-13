import 'package:flutter/material.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/services/auth_service.dart';
import 'package:lpg_station/services/role_config.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/confirm_box.dart';
import 'package:lpg_station/widget/night_ui.dart';

class ProfileScreen extends StatefulWidget {
  /// True when pushed from Home (shows a back button);
  /// false when it is a bottom-bar page (drivers).
  final bool showBack;
  const ProfileScreen({super.key, this.showBack = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<StationDto> _stations = [];
  bool _loadingStations = true;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    try {
      final s = await ApiService.getUserStations();
      if (mounted) setState(() => _stations = s);
    } catch (_) {
      // Stations are only informative here.
    } finally {
      if (mounted) setState(() => _loadingStations = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showConfirmBox(
      context,
      title: 'Sign out?',
      message: 'You will need your username and password to sign in again.',
      confirmLabel: 'Sign out',
      icon: Icons.logout,
    );
    if (!ok) return;
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'[\s._@-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final role = RoleConfig.label(AuthService.instance.userRole);
    final name = AuthService.instance.userName ?? role;

    final body = SafeArea(
      bottom: false,
      child: Column(
        children: [
          ScreenHeader(title: 'Profile', showBack: widget.showBack),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.card(),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          _initials(name),
                          style: const TextStyle(
                            color: AppColors.onAccent,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.badgeBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                role,
                                style: const TextStyle(
                                  color: AppColors.warnText,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionLabel('My stations', padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
                if (_loadingStations)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(
                      color: AppColors.accent,
                      backgroundColor: AppColors.border,
                    ),
                  )
                else if (_stations.isEmpty)
                  const Text(
                    'No stations assigned.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _stations
                        .map(
                          (s) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: AppTheme.card(radius: 10),
                            child: Text(
                              s.stationName,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Luqman Gas · Station app',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout, size: 20),
                    label: const Text(
                      'Sign out',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.dangerText,
                      backgroundColor: AppColors.dangerBg,
                      side: const BorderSide(color: AppColors.dangerBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Pushed from Home: it needs its own page. As a bottom-bar page it sits in MainLayout.
    return widget.showBack ? Scaffold(backgroundColor: AppColors.background, body: body) : body;
  }
}
