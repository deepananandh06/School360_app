import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/leave_models.dart';
import '../../core/models/staff_models.dart';
import '../../shared/widgets/paged_state.dart';
import '../shared/home_card.dart';

class LeaveRequestsScreen extends StatefulWidget {
  const LeaveRequestsScreen({super.key});

  @override
  State<LeaveRequestsScreen> createState() => _LeaveRequestsScreenState();
}

class _LeaveRequestsScreenState extends State<LeaveRequestsScreen> with PagedState<LeaveRequestsScreen, LeaveRequestRecord> {
  @override
  Future<PageResult<LeaveRequestRecord>> fetchPage(int page) => context.read<AppApis>().leave.myLeaves(page: page);

  bool _busy = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> _cancel(LeaveRequestRecord leave) async {
    final confirmed = await confirmAction(context, 'Cancel leave request?', 'Your pending request will be withdrawn.', 'Cancel request');
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.read<AppApis>().leave.cancel(leave.id);
      await reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeApiError(e))));
      }
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _openApplyDialog() async {
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _ApplyLeaveSheet(),
    );
    if (applied == true) reload();
  }

  Color _statusColor(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.approved:
        return const Color(0xFF16A34A);
      case LeaveStatus.pending:
        return const Color(0xFFD97706);
      case LeaveStatus.rejected:
        return const Color(0xFFDC2626);
      case LeaveStatus.cancelled:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text('Leave requests')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openApplyDialog,
        icon: const Icon(Icons.add),
        label: const Text('Apply for leave'),
      ),
      body: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(error!, style: TextStyle(color: scheme.error)),
              ),
            if (items == null && error == null) const Center(child: CircularProgressIndicator()),
            if (items != null && items!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.beach_access_outlined, size: 40, color: scheme.outline),
                    const SizedBox(height: 10),
                    Text('No leave requests yet', style: TextStyle(color: scheme.outline)),
                  ],
                ),
              ),
            if (items != null)
              for (final leave in items!)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(leave.leaveType.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _statusColor(leave.status).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              leave.status.label,
                              style: TextStyle(color: _statusColor(leave.status), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${DateFormat.yMMMd().format(leave.fromDate)} - ${DateFormat.yMMMd().format(leave.toDate)}'
                        ' \u00b7 ${leave.numberOfDays} day${leave.numberOfDays == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (leave.reason != null && leave.reason!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(leave.reason!),
                      ],
                      if (leave.reviewComment != null && leave.reviewComment!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('Reviewer note: ${leave.reviewComment}', style: Theme.of(context).textTheme.bodySmall),
                      ],
                      if (leave.status == LeaveStatus.pending) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _busy ? null : () => _cancel(leave),
                            child: const Text('Cancel request'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            loadMoreButton(),
          ],
        ),
      ),
    );
  }
}

class _ApplyLeaveSheet extends StatefulWidget {
  const _ApplyLeaveSheet();

  @override
  State<_ApplyLeaveSheet> createState() => _ApplyLeaveSheetState();
}

class _ApplyLeaveSheetState extends State<_ApplyLeaveSheet> {
  LeaveType _type = LeaveType.casual;
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now();
  final _reasonController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 180)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked != null) {
      setState(() {
        _from = picked.start;
        _to = picked.end;
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppApis>().leave.apply(
            leaveType: _type,
            fromDate: _from,
            toDate: _to,
            reason: _reasonController.text.trim(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Apply for leave', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          DropdownButtonFormField<LeaveType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Leave type'),
            items: LeaveType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.label))).toList(),
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range),
            label: Text('${DateFormat.yMMMd().format(_from)} - ${DateFormat.yMMMd().format(_to)}'),
            onPressed: _pickRange,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Reason (optional)', alignLabelWithHint: true),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Submit request'),
            ),
          ),
        ],
      ),
    );
  }
}
