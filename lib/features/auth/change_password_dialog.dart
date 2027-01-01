import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import 'session_provider.dart';

/// The backend revokes refresh tokens on a password change, so a successful
/// change signs the user out to log in again.
Future<void> changePasswordAndSignOut(BuildContext context) async {
  final apis = context.read<AppApis>();
  final session = context.read<SessionProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final changed = await showDialog<bool>(
    context: context,
    builder: (_) => ChangePasswordDialog(onSubmit: apis.auth.changePassword),
  );
  if (changed != true) return;
  messenger.showSnackBar(const SnackBar(content: Text('Password changed. Please sign in again.')));
  await session.logout();
}

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key, required this.onSubmit});

  final Future<void> Function(String currentPassword, String newPassword) onSubmit;

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_current.text, _next.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = describeApiError(e);
        });
      }
    }
  }

  Widget _field(TextEditingController controller, String label, String? Function(String) validate) {
    return TextFormField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(labelText: label),
      validator: (v) => validate(v ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change password'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_current, 'Current password', (v) => v.isEmpty ? 'Enter your current password' : null),
              _field(_next, 'New password', (v) => v.length < 12 ? 'Minimum 12 characters' : null),
              _field(_confirm, 'Confirm new password', (v) => v != _next.text ? 'Passwords do not match' : null),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: _busy ? null : _submit, child: const Text('Update')),
      ],
    );
  }
}
