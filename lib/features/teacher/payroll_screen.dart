import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/payroll_models.dart';

/// A teacher/staff member's own payslip history. There is no app-facing
/// "salary structure" screen -- SALARY_STRUCTURE is admin/HR only -- but
/// every payslip here carries the full pay breakdown that structure
/// produced, so that is how pay components actually surface in the app.
class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  List<Payslip>? _payslips;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final page = await context.read<AppApis>().payroll.myPayroll();
      setState(() => _payslips = page.content);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text('My payslips')),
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
            if (_payslips == null && _error == null) const Center(child: CircularProgressIndicator()),
            if (_payslips != null && _payslips!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 40, color: scheme.outline),
                    const SizedBox(height: 10),
                    Text('No payslips yet', style: TextStyle(color: scheme.outline)),
                  ],
                ),
              ),
            if (_payslips != null)
              for (final p in _payslips!) _PayslipCard(payslip: p),
          ],
        ),
      ),
    );
  }
}

class _PayslipCard extends StatefulWidget {
  const _PayslipCard({required this.payslip});
  final Payslip payslip;

  @override
  State<_PayslipCard> createState() => _PayslipCardState();
}

class _PayslipCardState extends State<_PayslipCard> {
  bool _expanded = false;

  Color _statusColor(BuildContext context, PayrollStatus status) {
    switch (status) {
      case PayrollStatus.paid:
        return const Color(0xFF16A34A);
      case PayrollStatus.pending:
        return const Color(0xFFD97706);
      case PayrollStatus.cancelled:
        return const Color(0xFFDC2626);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payslip;
    final scheme = Theme.of(context).colorScheme;
    final statusColor = _statusColor(context, p.status);
    final monthLabel = p.payMonth >= 1 && p.payMonth <= 12 ? monthNames[p.payMonth - 1] : '${p.payMonth}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('$monthLabel ${p.payYear}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(p.status.label, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '\u20b9${p.netSalary.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    Text('net pay', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    const Spacer(),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: scheme.outline),
                  ],
                ),
                if (_expanded) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text('Earnings', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 6),
                  _row('Basic salary', p.basicSalary),
                  _row('HRA', p.hra),
                  _row('DA', p.da),
                  _row('Conveyance', p.conveyanceAllowance),
                  _row('Medical allowance', p.medicalAllowance),
                  _row('Other allowances', p.otherAllowances),
                  _row('Gross salary', p.grossSalary, bold: true),
                  const SizedBox(height: 12),
                  Text('Deductions', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 6),
                  _row('Provident fund', p.providentFund),
                  _row('Professional tax', p.professionalTax),
                  _row('Other deductions', p.otherDeductions),
                  _row('Total deductions', p.totalDeductions, bold: true),
                  if (p.paidOn != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Paid on ${p.paidOn!.day}/${p.paidOn!.month}/${p.paidOn!.year}'
                      '${p.paymentMode != null ? ' \u00b7 ${p.paymentMode}' : ''}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, double value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text('\u20b9${value.toStringAsFixed(0)}', style: style),
        ],
      ),
    );
  }
}
