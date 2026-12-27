import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/notification_models.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _notifications;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final page = await context.read<AppApis>().notification.myNotifications();
      setState(() => _notifications = page.content);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _markRead(AppNotification n) async {
    if (n.isRead) return;
    final apis = context.read<AppApis>();
    setState(() {
      _notifications = _notifications!
          .map((x) => x.id == n.id
              ? AppNotification(id: x.id, title: x.title, message: x.message, type: x.type, isRead: true, createdAt: x.createdAt)
              : x)
          .toList();
    });
    try {
      await apis.notification.markAsRead(n.id);
    } catch (_) {
      // Non-fatal -- the read state is cosmetic and will reconcile on next refresh.
    }
  }

  Future<void> _markAllRead() async {
    setState(() => _busy = true);
    try {
      await context.read<AppApis>().notification.markAllAsRead();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      setState(() => _busy = false);
    }
  }

  IconData _iconFor(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.announcement:
        return Icons.campaign_outlined;
      case AppNotificationType.feeReminder:
        return Icons.currency_rupee;
      case AppNotificationType.examResult:
        return Icons.grade_outlined;
      case AppNotificationType.attendanceAlert:
        return Icons.event_busy_outlined;
      case AppNotificationType.dailyDigest:
        return Icons.today_outlined;
      case AppNotificationType.substituteAssignment:
        return Icons.swap_horiz;
      case AppNotificationType.general:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasUnread = _notifications?.any((n) => !n.isRead) ?? false;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _busy ? null : _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_error!, style: TextStyle(color: scheme.error)),
              ),
            if (_notifications == null && _error == null) const Center(child: CircularProgressIndicator()),
            if (_notifications != null && _notifications!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.notifications_none, size: 40, color: scheme.outline),
                    const SizedBox(height: 10),
                    Text('No notifications yet', style: TextStyle(color: scheme.outline)),
                  ],
                ),
              ),
            if (_notifications != null)
              for (final n in _notifications!)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: n.isRead ? scheme.surface : scheme.primaryContainer.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _markRead(n),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: scheme.secondaryContainer,
                              child: Icon(_iconFor(n.type), size: 18, color: scheme.onSecondaryContainer),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    n.title,
                                    style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(n.message, style: Theme.of(context).textTheme.bodySmall),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat.yMMMd().add_jm().format(n.createdAt),
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            if (!n.isRead)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
