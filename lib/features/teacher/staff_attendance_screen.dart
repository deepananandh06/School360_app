import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/device/biometric_helper.dart';
import '../../core/device/device_identity.dart';
import '../../core/device/wifi_helper.dart';
import '../../core/models/staff_attendance_models.dart';

/// Self-service attendance for the signed-in teacher/staff member.
///
/// Check-in is only ever allowed from here (never a plain "mark myself
/// present" button) because the backend requires three things to line up
/// first: this is the device paired to this account, the phone is on the
/// school's WiFi, and the user just passed a fingerprint (or password)
/// step-up. This screen's only job is to collect those three proofs and
/// hand them to the API -- the actual enforcement is all server-side.
class StaffAttendanceScreen extends StatefulWidget {
  const StaffAttendanceScreen({super.key});

  @override
  State<StaffAttendanceScreen> createState() => _StaffAttendanceScreenState();
}

class _StaffAttendanceScreenState extends State<StaffAttendanceScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;

  StaffDevice? _device;
  List<StaffAttendanceRecord> _history = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final apis = context.read<AppApis>();
    try {
      final device = await apis.staffAttendance.myDevice();
      final page = await apis.staffAttendance.myAttendance();
      setState(() {
        _device = device;
        _history = page.content;
      });
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _loading = false);
    }
  }

  StaffAttendanceRecord? get _todayRecord {
    final today = DateTime.now();
    for (final r in _history) {
      if (r.attendanceDate.year == today.year &&
          r.attendanceDate.month == today.month &&
          r.attendanceDate.day == today.day) {
        return r;
      }
    }
    return null;
  }

  Future<void> _registerDevice() async {
    final apis = context.read<AppApis>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final deviceId = await DeviceIdentity.getOrCreate();
      final result = await apis.staffAttendance.registerDevice(deviceId);
      await AttendanceSecretStore.save(result.deviceSecret);
      await _load();
      if (mounted) {
        _showSnack('This device is now registered for attendance check-in.', icon: Icons.verified_outlined);
      }
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _checkIn() async {
    final apis = context.read<AppApis>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final deviceId = await DeviceIdentity.getOrCreate();

      final bssid = await WifiHelper.currentBssid();
      if (bssid == null) {
        setState(() => _error =
            'Could not confirm you are on the school WiFi. Connect to it, allow location access when prompted, and try again.');
        return;
      }

      String? biometricSecret;
      String? password;

      final storedSecret = await AttendanceSecretStore.read();
      final biometricReady = storedSecret != null && await BiometricHelper.isAvailable();

      if (biometricReady && await BiometricHelper.authenticate()) {
        biometricSecret = storedSecret;
      } else {
        if (!mounted) return;
        password = await _askPassword();
        if (password == null) return; // user cancelled
      }

      final record = await apis.staffAttendance.checkIn(
        deviceId: deviceId,
        wifiBssid: bssid,
        biometricSecret: biometricSecret,
        password: password,
      );

      setState(() => _history = [record, ..._history]);
      if (mounted) {
        _showSnack(
          'Checked in at ${DateFormat.jm().format(record.checkInTime ?? DateTime.now())}',
          icon: Icons.check_circle_outline,
        );
      }
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _busy = false);
    }
  }

  void _showSnack(String message, {required IconData icon}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Future<String?> _askPassword() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm your password'),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Account password',
            prefixIcon: Icon(Icons.lock_outline),
          ),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: const Text('Confirm')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('My attendance'),
            Text(
              DateFormat.yMMMMEEEEd().format(DateTime.now()),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (_error != null) _buildErrorBanner(),
                  if (_device == null) _buildRegisterCard() else _buildStatusHero(),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Text('Recent history', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(width: 8),
                      if (_history.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_history.length}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_history.isEmpty) _buildEmptyHistory(),
                  for (final record in _history) _buildHistoryTile(record),
                ],
              ),
            ),
    );
  }

  Widget _buildErrorBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(_error!, style: TextStyle(color: scheme.onErrorContainer)),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterCard() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.primaryContainer.withValues(alpha: 0.5)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: scheme.primary,
            child: const Icon(Icons.phonelink_lock, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Text(
            'Set up this device',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Register this phone once. After that, attendance can only be marked from this device, on the school WiFi.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onPrimaryContainer.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _registerDevice,
              icon: _busy
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Icon(Icons.add_moderator_outlined),
              label: const Text('Register this device'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusHero() {
    final scheme = Theme.of(context).colorScheme;
    final today = _todayRecord;

    if (today != null) {
      final meta = _statusMeta(context, today.status);
      return Container(
        decoration: BoxDecoration(
          color: meta.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: meta.color.withValues(alpha: 0.25)),
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(radius: 26, backgroundColor: meta.color, child: Icon(meta.icon, color: Colors.white)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    today.checkInTime != null ? "You're checked in" : "Marked ${today.status.label.toLowerCase()}",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    today.checkInTime != null
                        ? 'Since ${DateFormat.jm().format(today.checkInTime!)} \u00b7 ${today.markedVia.label}'
                        : today.markedVia.label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 24, backgroundColor: scheme.primary, child: const Icon(Icons.fingerprint, color: Colors.white)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  "Mark today's attendance",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _requirementRow(icon: Icons.wifi, label: 'Connected to the school WiFi'),
          const SizedBox(height: 10),
          _requirementRow(icon: Icons.fingerprint, label: 'Verify with fingerprint or password'),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: _busy
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Icon(Icons.fingerprint),
              onPressed: _busy ? null : _checkIn,
              label: const Text('Check in now'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requirementRow({required IconData icon, required String label}) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: scheme.onSecondaryContainer),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }

  Widget _buildEmptyHistory() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.history_toggle_off, size: 40, color: scheme.outline),
          const SizedBox(height: 10),
          Text('No attendance records yet', style: TextStyle(color: scheme.outline)),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(StaffAttendanceRecord record) {
    final meta = _statusMeta(context, record.status);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 48,
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(color: meta.color, borderRadius: BorderRadius.circular(4)),
          ),
          CircleAvatar(radius: 16, backgroundColor: meta.color.withValues(alpha: 0.15), child: Icon(meta.icon, size: 16, color: meta.color)),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_relativeDate(record.attendanceDate), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    record.checkInTime != null
                        ? '${record.status.label} \u00b7 checked in ${DateFormat.jm().format(record.checkInTime!)}'
                        : '${record.status.label} (${record.markedVia.label})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  String _relativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat.yMMMd().format(date);
  }

  _StatusMeta _statusMeta(BuildContext context, StaffAttendanceStatus status) {
    switch (status) {
      case StaffAttendanceStatus.present:
        return _StatusMeta(const Color(0xFF16A34A), Icons.check_circle);
      case StaffAttendanceStatus.absent:
        return _StatusMeta(const Color(0xFFDC2626), Icons.cancel);
      case StaffAttendanceStatus.late:
        return _StatusMeta(const Color(0xFFD97706), Icons.schedule);
      case StaffAttendanceStatus.halfDay:
        return _StatusMeta(const Color(0xFF2563EB), Icons.incomplete_circle);
      case StaffAttendanceStatus.onLeave:
        return _StatusMeta(const Color(0xFF7C3AED), Icons.beach_access);
    }
  }
}

class _StatusMeta {
  const _StatusMeta(this.color, this.icon);
  final Color color;
  final IconData icon;
}
