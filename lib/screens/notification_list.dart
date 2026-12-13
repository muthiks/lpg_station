// lib/screens/notification_list.dart

import 'package:flutter/material.dart';
import 'package:lpg_station/models/notification_model.dart';
import 'package:lpg_station/services/notification_service.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  final NotificationService _notificationService = NotificationService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    await _notificationService.fetchNotifications();
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final items = _notificationService.notifications;
    final today = items.where((n) => _isToday(n.dateAdded)).toList();
    final earlier = items.where((n) => !_isToday(n.dateAdded)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'Notifications',
              showBack: true,
              actions: [
                if (items.any((n) => !n.read))
                  TextButton(
                    onPressed: () async {
                      await _notificationService.markAllAsRead();
                      _loadNotifications();
                    },
                    style: TextButton.styleFrom(foregroundColor: AppColors.accentText),
                    child: const Text('Mark all read', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : RefreshIndicator(
                      color: AppColors.accent,
                      backgroundColor: AppColors.surface,
                      onRefresh: _loadNotifications,
                      child: items.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 80),
                                EmptyState(
                                  icon: Icons.notifications_off_outlined,
                                  title: 'No notifications',
                                  message: 'Sale and delivery updates show up here.',
                                ),
                              ],
                            )
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              children: [
                                if (today.isNotEmpty) ...[
                                  const SectionLabel('Today', padding: EdgeInsets.fromLTRB(0, 14, 0, 8)),
                                  for (final n in today) _tile(n),
                                ],
                                if (earlier.isNotEmpty) ...[
                                  const SectionLabel('Earlier', padding: EdgeInsets.fromLTRB(0, 14, 0, 8)),
                                  for (final n in earlier) _tile(n),
                                ],
                              ],
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  (IconData, Color, Color) _look(NotificationModel n) {
    final st = (n.saleStatus ?? '').toLowerCase();
    if (st.contains('deliver')) return (Icons.check, AppColors.successBg, AppColors.success);
    if (st.contains('dispatch')) return (Icons.local_shipping_outlined, AppColors.badgeBg, AppColors.warnText);
    return (Icons.receipt_long_outlined, AppColors.raised, AppColors.info);
  }

  Widget _tile(NotificationModel n) {
    final (icon, bg, fg) = _look(n);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: n.read ? AppColors.surface : AppColors.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: n.read ? AppColors.border : AppColors.borderStrong),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            if (!n.read) {
              await _notificationService.markAsRead(n.notificationID);
              _loadNotifications();
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: n.read ? AppColors.raised : bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: n.read ? AppColors.textMuted : fg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              n.saleStatus?.isNotEmpty == true ? n.saleStatus! : n.invoiceNo,
                              style: TextStyle(
                                color: n.read ? AppColors.textSoft : AppColors.text,
                                fontSize: 14,
                                fontWeight: n.read ? FontWeight.w600 : FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeago.format(n.dateAdded),
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        n.description,
                        style: TextStyle(
                          color: n.read ? AppColors.textMuted : AppColors.textSoft,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      if (n.saleStatus?.isNotEmpty == true) ...[
                        const SizedBox(height: 2),
                        Text(n.invoiceNo, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ],
                  ),
                ),
                if (!n.read) ...[
                  const SizedBox(width: 8),
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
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
