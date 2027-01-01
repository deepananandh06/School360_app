import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/parent_models.dart';
import '../../core/models/staff_models.dart';
import '../../shared/widgets/paged_state.dart';
import '../shared/home_card.dart';

class LibraryTab extends StatefulWidget {
  const LibraryTab({super.key, required this.studentId});
  final int studentId;

  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> with PagedState<LibraryTab, BookIssue> {
  @override
  Future<PageResult<BookIssue>> fetchPage(int page) =>
      context.read<AppApis>().parent.bookIssues(widget.studentId, page: page);

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) Text(error!, style: TextStyle(color: scheme.error)),
          if (items == null && error == null) const Center(child: CircularProgressIndicator()),
          if (items != null && items!.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No books issued yet.')),
          for (final b in items ?? <BookIssue>[])
            Card(
              child: ListTile(
                title: Text(b.bookTitle),
                subtitle: Text(
                  'Issued ${b.issuedDate} \u00b7 Due ${b.dueDate}'
                  '${b.returnedDate != null ? ' \u00b7 Returned ${b.returnedDate}' : ''}'
                  '${b.fineAmount != null ? ' \u00b7 Fine \u20b9${b.fineAmount!.toStringAsFixed(0)}' : ''}',
                ),
                trailing: Text(
                  b.overdue ? 'OVERDUE' : b.status,
                  style: b.overdue ? TextStyle(color: scheme.error) : null,
                ),
              ),
            ),
          loadMoreButton(),
        ],
      ),
    );
  }
}

class TransportTab extends StatefulWidget {
  const TransportTab({super.key, required this.studentId});
  final int studentId;

  @override
  State<TransportTab> createState() => _TransportTabState();
}

class _TransportTabState extends State<TransportTab> {
  late final Future<TransportAssignment?> _future = context.read<AppApis>().parent.transport(widget.studentId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TransportAssignment?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text(describeApiError(snapshot.error!)));
        }
        final t = snapshot.data;
        if (t == null) return const Center(child: Text('No transport route assigned yet.'));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(title: const Text('Route'), subtitle: Text(t.routeName)),
            ListTile(title: const Text('Vehicle'), subtitle: Text(t.vehicleNumber)),
            ListTile(title: const Text('Pickup point'), subtitle: Text(t.pickupPoint ?? '-')),
            ListTile(title: const Text('Drop point'), subtitle: Text(t.dropPoint ?? '-')),
          ],
        );
      },
    );
  }
}

class GatePassTab extends StatefulWidget {
  const GatePassTab({super.key, required this.studentId});
  final int studentId;

  @override
  State<GatePassTab> createState() => _GatePassTabState();
}

class _GatePassTabState extends State<GatePassTab> with PagedState<GatePassTab, GatePass> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  DateTime? _pickup;
  bool _busy = false;

  @override
  Future<PageResult<GatePass>> fetchPage(int page) =>
      context.read<AppApis>().parent.gatePasses(widget.studentId, page: page);

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickPickupTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _pickup ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_pickup ?? DateTime.now()));
    if (time == null || !mounted) return;
    setState(() => _pickup = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      if (mounted) await reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _request() async {
    if (!_formKey.currentState!.validate()) return;
    final pickup = _pickup;
    if (pickup == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a pickup time.')));
      return;
    }
    final api = context.read<AppApis>().parent;
    await _run(() async {
      await api.requestGatePass(studentId: widget.studentId, reason: _reason.text.trim(), pickupTime: pickup);
      _reason.clear();
      _pickup = null;
    }, 'Gate pass requested');
  }

  Future<void> _cancel(GatePass pass) async {
    final api = context.read<AppApis>().parent;
    final confirmed = await confirmAction(context, 'Cancel gate pass?', pass.reason, 'Cancel pass');
    if (confirmed && mounted) await _run(() => api.cancelGatePass(pass.id), 'Gate pass cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat.yMMMd().add_jm();
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _reason,
              decoration: const InputDecoration(labelText: 'Reason'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a reason' : null,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.schedule),
            label: Text(_pickup == null ? 'Choose pickup time' : format.format(_pickup!)),
            onPressed: _pickPickupTime,
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : _request, child: const Text('Request gate pass')),
          const SizedBox(height: 16),
          if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (items == null && error == null) const Center(child: CircularProgressIndicator()),
          if (items != null && items!.isEmpty) const Text('No gate pass requests yet.'),
          for (final g in items ?? <GatePass>[])
            Card(
              child: ListTile(
                title: Text(g.reason),
                subtitle: Text(
                  'Pickup ${format.format(g.pickupTime)} \u00b7 ${g.status}'
                  '${g.remarks?.isNotEmpty == true ? '\n${g.remarks}' : ''}',
                ),
                trailing: g.canCancel
                    ? TextButton(onPressed: _busy ? null : () => _cancel(g), child: const Text('Cancel'))
                    : null,
              ),
            ),
          loadMoreButton(),
        ],
      ),
    );
  }
}
