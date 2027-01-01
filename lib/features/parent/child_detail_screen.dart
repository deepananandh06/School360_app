import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/attendance_models.dart';
import '../../core/models/exam_models.dart';
import '../../core/models/fee_models.dart';
import '../../core/models/homework_models.dart';
import '../../core/models/marks_models.dart';
import '../../core/models/message_models.dart';
import '../../core/models/parent_models.dart';
import '../../core/models/staff_models.dart';
import '../../core/models/student_models.dart';
import '../../core/utils/file_opener.dart';
import '../../shared/widgets/paged_state.dart';
import 'child_services_tabs.dart';
import 'class_selector.dart';

class ChildDetailScreen extends StatelessWidget {
  const ChildDetailScreen({super.key, required this.student});

  final StudentSummary student;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 9,
      child: Scaffold(
        appBar: AppBar(
          title: Text(student.fullName),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Fees'),
              Tab(text: 'Attendance'),
              Tab(text: 'Homework'),
              Tab(text: 'Report card'),
              Tab(text: 'Messages'),
              Tab(text: 'Library'),
              Tab(text: 'Transport'),
              Tab(text: 'Gate pass'),
              Tab(text: 'Profile'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _FeesTab(studentId: student.id),
            ClassSelector(studentId: student.id, builder: (_, id) => _AttendanceSection(assignmentId: id)),
            ClassSelector(studentId: student.id, builder: (_, id) => _HomeworkSection(assignmentId: id)),
            _ReportCardTab(studentId: student.id),
            _MessagesTab(studentId: student.id),
            LibraryTab(studentId: student.id),
            TransportTab(studentId: student.id),
            GatePassTab(studentId: student.id),
            _ProfileTab(student: student),
          ],
        ),
      ),
    );
  }
}

class _FeesTab extends StatefulWidget {
  const _FeesTab({required this.studentId});
  final int studentId;

  @override
  State<_FeesTab> createState() => _FeesTabState();
}

class _FeesTabState extends State<_FeesTab> {
  List<StudentFeeAssignment>? _fees;
  String? _error;
  bool _pendingOnly = true;

  late final Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    _load();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _payOnline(StudentFeeAssignment fee) async {
    final apis = context.read<AppApis>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final order = await apis.payment.createOrder(studentFeeAssignmentId: fee.id, amount: fee.balance);
      _razorpay.open({
        'key': order.razorpayKeyId,
        'order_id': order.orderId,
        'amount': order.amountInPaise,
        'currency': order.currency,
        'name': 'School fee payment',
        'description': fee.feeType,
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeApiError(e))));
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AppApis>().payment.verify(
            razorpayOrderId: response.orderId!,
            razorpayPaymentId: response.paymentId!,
            razorpaySignature: response.signature!,
          );
      messenger.showSnackBar(const SnackBar(content: Text('Payment successful')));
      await _load();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Payment went through but could not be confirmed: ${describeApiError(e)}')),
      );
    }
  }

  void _onPaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment ${response.code == 2 ? 'cancelled' : 'failed'}.')),
    );
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Selected wallet: ${response.walletName ?? ''}')),
    );
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final apis = context.read<AppApis>();
    try {
      final fees = _pendingOnly
          ? await apis.fee.pendingFees(widget.studentId)
          : await apis.fee.allFees(widget.studentId);
      setState(() => _fees = fees);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Pending')),
              ButtonSegment(value: false, label: Text('All')),
            ],
            selected: {_pendingOnly},
            onSelectionChanged: (s) {
              setState(() => _pendingOnly = s.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (_fees == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_fees != null && _fees!.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nothing to show.')),
          if (_fees != null)
            for (final fee in _fees!)
              Card(
                child: ListTile(
                  title: Text(fee.feeType),
                  subtitle: Text('Due: ${fee.dueDate ?? '-'} \u00b7 ${fee.status}'),
                  onTap: () => _showPayments(fee),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('\u20b9${fee.balance.toStringAsFixed(0)}'),
                      if (fee.balance > 0) ...[
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 28,
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () => _payOnline(fee),
                            child: const Text('Pay', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _showPayments(StudentFeeAssignment fee) async {
    final apis = context.read<AppApis>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => FutureBuilder<List<FeePayment>>(
        future: apis.fee.payments(fee.id),
        builder: (context, snapshot) {
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${fee.feeType} \u00b7 payments',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
                  if (snapshot.hasError)
                    Text(describeApiError(snapshot.error!), style: TextStyle(color: scheme.error)),
                  if (snapshot.hasData && snapshot.data!.isEmpty) const Text('No payments recorded yet.'),
                  if (snapshot.hasData)
                    for (final payment in snapshot.data!)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('\u20b9${payment.amountPaid.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text(
                                    '${payment.paymentDate} \u00b7 ${payment.paymentMode}'
                                    '${payment.receiptNumber != null ? ' \u00b7 ${payment.receiptNumber}' : ''}',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            Text('Bal \u20b9${payment.balanceAfterPayment.toStringAsFixed(0)}', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AttendanceSection extends StatefulWidget {
  const _AttendanceSection({required this.assignmentId});
  final int assignmentId;

  @override
  State<_AttendanceSection> createState() => _AttendanceSectionState();
}

class _AttendanceSectionState extends State<_AttendanceSection> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();
  AttendanceSummary? _summary;
  List<AttendanceDay> _days = [];
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final apis = context.read<AppApis>();
    setState(() {
      _summary = null;
      _error = null;
    });
    try {
      final summary = await apis.attendance.studentSummary(
        studentClassAssignmentId: widget.assignmentId,
        fromDate: _from,
        toDate: _to,
      );
      final days = await apis.parent.attendanceHistory(
        studentClassAssignmentId: widget.assignmentId,
        fromDate: _from,
        toDate: _to,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _summary = summary;
        _days = days;
      });
    } catch (e) {
      if (mounted && request == _request) setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked != null && mounted) {
      setState(() {
        _from = picked.start;
        _to = picked.end;
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text('${DateFormat.yMMMd().format(_from)} - ${DateFormat.yMMMd().format(_to)}'),
          onPressed: _pickRange,
        ),
        const SizedBox(height: 12),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (summary == null && _error == null) const Center(child: CircularProgressIndicator()),
        if (summary != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${summary.attendancePercentage.toStringAsFixed(1)}% present',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Present: ${summary.presentSessions}'),
                  Text('Absent: ${summary.absentSessions}'),
                  Text('Late: ${summary.lateSessions}'),
                  Text('Half day: ${summary.halfDaySessions}'),
                  Text('Total sessions: ${summary.totalSessions}'),
                ],
              ),
            ),
          ),
          for (final d in _days)
            ListTile(
              dense: true,
              title: Text('${d.date} \u00b7 ${d.session}'),
              trailing: Text(d.status.replaceAll('_', ' ')),
            ),
        ],
      ],
    );
  }
}

class _ReportCardTab extends StatefulWidget {
  const _ReportCardTab({required this.studentId});
  final int studentId;

  @override
  State<_ReportCardTab> createState() => _ReportCardTabState();
}

class _ReportCardTabState extends State<_ReportCardTab> {
  List<Exam>? _exams;
  int? _examId;
  ReportCard? _card;
  String? _error;
  bool _loading = false;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    try {
      final page = await context.read<AppApis>().exam.getAll(size: 200);
      if (mounted) setState(() => _exams = page.content);
    } catch (e) {
      if (mounted) setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _load() async {
    final examId = _examId;
    if (examId == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _card = null;
    });
    try {
      final card = await context.read<AppApis>().marks.reportCard(examId: examId, studentId: widget.studentId);
      if (mounted && examId == _examId) setState(() => _card = card);
    } catch (e) {
      if (mounted && examId == _examId) setState(() => _error = describeApiError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _downloadPdf() async {
    final examId = _examId;
    if (examId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _downloading = true);
    try {
      final bytes = await context.read<AppApis>().marks.downloadReportCardPdf(
            studentId: widget.studentId,
            examId: examId,
          );
      final error = await openDownloadedBytes(bytes, 'report-card-$examId.pdf');
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text('Could not open PDF: $error')));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_exams == null && _error == null) const Center(child: CircularProgressIndicator()),
        if (_exams != null && _exams!.isEmpty) const Text('No exams have been scheduled yet.'),
        if (_exams != null && _exams!.isNotEmpty)
          DropdownButtonFormField<int>(
            initialValue: _examId,
            decoration: const InputDecoration(labelText: 'Exam'),
            items: [for (final e in _exams!) DropdownMenuItem(value: e.id, child: Text(e.name))],
            onChanged: (v) {
              setState(() => _examId = v);
              _load();
            },
          ),
        const SizedBox(height: 16),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (_card != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(_card!.examName, style: Theme.of(context).textTheme.titleLarge),
              ),
              OutlinedButton.icon(
                onPressed: _downloading ? null : _downloadPdf,
                icon: _downloading
                    ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('PDF'),
              ),
            ],
          ),
          Text('${_card!.totalMarksObtained.toStringAsFixed(0)} / ${_card!.totalMaxMarks.toStringAsFixed(0)}'
              ' (${_card!.percentage.toStringAsFixed(1)}%)'),
          if (_card!.overallResult != null) Text('Result: ${_card!.overallResult}'),
          const SizedBox(height: 12),
          for (final mark in _card!.subjects)
            Card(
              child: ListTile(
                title: Text(mark.subjectName),
                subtitle: mark.grade != null ? Text('Grade: ${mark.grade}') : null,
                trailing: Text('${mark.marksObtained.toStringAsFixed(0)}${mark.maxMarks != null ? '/${mark.maxMarks!.toStringAsFixed(0)}' : ''}'),
              ),
            ),
        ],
      ],
    );
  }
}

class _MessagesTab extends StatefulWidget {
  const _MessagesTab({required this.studentId});
  final int studentId;

  @override
  State<_MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<_MessagesTab> {
  List<ParentMessage>? _messages;
  String? _error;
  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _bodyController.text.trim();
    if (body.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      await context.read<AppApis>().message.send(
            studentId: widget.studentId,
            subject: _subjectController.text.trim(),
            body: body,
          );
      if (!mounted) return;
      _subjectController.clear();
      _bodyController.clear();
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final messages = await context.read<AppApis>().message.forStudent(widget.studentId);
      if (mounted) setState(() => _messages = messages);
    } catch (e) {
      if (mounted) setState(() => _error = describeApiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _subjectController, decoration: const InputDecoration(labelText: 'Subject (optional)')),
          const SizedBox(height: 8),
          TextField(
            controller: _bodyController,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Message to the school'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _sending ? null : _send, icon: const Icon(Icons.send), label: const Text('Send')),
          const SizedBox(height: 12),
          if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (_messages == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_messages != null && _messages!.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No messages yet.')),
          if (_messages != null)
            for (final m in _messages!)
              Card(
                child: ListTile(
                  title: Text(m.subject?.isNotEmpty == true ? m.subject! : '(No subject)'),
                  subtitle: Text(m.body),
                  trailing: Text(m.senderName, style: Theme.of(context).textTheme.bodySmall),
                ),
              ),
        ],
      ),
    );
  }
}

class _HomeworkSection extends StatefulWidget {
  const _HomeworkSection({required this.assignmentId});
  final int assignmentId;

  @override
  State<_HomeworkSection> createState() => _HomeworkSectionState();
}

class _HomeworkSectionState extends State<_HomeworkSection> with PagedState<_HomeworkSection, Homework> {
  @override
  Future<PageResult<Homework>> fetchPage(int page) =>
      context.read<AppApis>().homework.forStudent(widget.assignmentId, page: page);

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) Text(error!, style: TextStyle(color: scheme.error)),
        if (items == null && error == null) const Center(child: CircularProgressIndicator()),
        if (items != null && items!.isEmpty)
          const Padding(padding: EdgeInsets.only(top: 16), child: Text('No homework posted for this class yet.')),
        for (final h in items ?? <Homework>[])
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
                Text(h.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '${h.subjectName} \u00b7 ${h.teacherName}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
                if (h.description != null && h.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(h.description!),
                ],
                const SizedBox(height: 8),
                Text('Due ${h.dueDate.day}/${h.dueDate.month}/${h.dueDate.year}', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        loadMoreButton(),
      ],
    );
  }
}

class _ProfileTab extends StatefulWidget {
  const _ProfileTab({required this.student});
  final StudentSummary student;

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  bool _requestingCertificate = false;

  Future<void> _requestBonafide() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _requestingCertificate = true);
    try {
      final bytes = await context.read<AppApis>().certificate.bonafide(widget.student.id);
      final error = await openDownloadedBytes(bytes, 'bonafide-${widget.student.id}.pdf');
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text('Could not open PDF: $error')));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      if (mounted) setState(() => _requestingCertificate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (label, value) in [
          ('Admission number', widget.student.admissionNumber),
          ('Gender', widget.student.gender),
          ('Date of birth', widget.student.dateOfBirth),
          ('Blood group', widget.student.bloodGroup),
          ('Status', widget.student.status),
        ])
          ListTile(dense: true, title: Text(label), trailing: Text(value == null || value.isEmpty ? '-' : value)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _requestingCertificate ? null : _requestBonafide,
          icon: _requestingCertificate
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.verified_outlined, size: 18),
          label: const Text('Download bonafide certificate'),
        ),
        const SizedBox(height: 16),
        if (widget.student.documents.isEmpty)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.folder_off_outlined, size: 40, color: scheme.outline),
                const SizedBox(height: 10),
                Text('No documents on file', style: TextStyle(color: scheme.outline)),
              ],
            ),
          ),
        for (final doc in widget.student.documents)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: scheme.secondaryContainer,
                child: Icon(Icons.description_outlined, size: 18, color: scheme.onSecondaryContainer),
              ),
              title: Text(doc.documentName),
              subtitle: Text(doc.typeLabel),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => _openDocument(context, doc.fileUrl),
            ),
          ),
      ],
    );
  }

  Future<void> _openDocument(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);
    try {
      final opened = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        messenger.showSnackBar(const SnackBar(content: Text('Could not open this document link.')));
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not open this document link.')));
    }
  }
}
