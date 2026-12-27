import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/announcement_models.dart';
import '../auth/session_provider.dart';

/// Shared between Teacher and Parent: PARENT and NON_TEACHING can only
/// view, TEACHING can also post (ANNOUNCEMENT canAdd=true only for
/// TEACHING in the role's permission template).
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<Announcement>? _announcements;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final page = await context.read<AppApis>().announcement.getAll();
      setState(() => _announcements = page.content);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _openComposeSheet() async {
    final posted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _ComposeAnnouncementSheet(),
    );
    if (posted == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canPost = context.watch<SessionProvider>().role.isTeachingStaff;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text('Announcements')),
      floatingActionButton: canPost
          ? FloatingActionButton.extended(
              onPressed: _openComposeSheet,
              icon: const Icon(Icons.campaign_outlined),
              label: const Text('Post'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, canPost ? 88 : 16),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_error!, style: TextStyle(color: scheme.error)),
              ),
            if (_announcements == null && _error == null) const Center(child: CircularProgressIndicator()),
            if (_announcements != null && _announcements!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.campaign_outlined, size: 40, color: scheme.outline),
                    const SizedBox(height: 10),
                    Text('No announcements yet', style: TextStyle(color: scheme.outline)),
                  ],
                ),
              ),
            if (_announcements != null)
              for (final a in _announcements!)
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
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: scheme.primaryContainer,
                            child: Icon(Icons.campaign, size: 16, color: scheme.onPrimaryContainer),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(a.message),
                      const SizedBox(height: 8),
                      Text(
                        '${DateFormat.yMMMd().add_jm().format(a.publishedAt)}${a.className != null ? ' \u00b7 ${a.className}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ComposeAnnouncementSheet extends StatefulWidget {
  const _ComposeAnnouncementSheet();

  @override
  State<_ComposeAnnouncementSheet> createState() => _ComposeAnnouncementSheetState();
}

class _ComposeAnnouncementSheetState extends State<_ComposeAnnouncementSheet> {
  AnnouncementAudience _audience = AnnouncementAudience.myStudentsParents;
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  bool _sendEmail = false;
  bool _busy = false;
  String? _error;

  static const _teacherAudiences = [
    AnnouncementAudience.myStudentsParents,
    AnnouncementAudience.parents,
    AnnouncementAudience.students,
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty || _messageController.text.trim().isEmpty) {
      setState(() => _error = 'Title and message are required.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppApis>().announcement.create(
            title: _titleController.text.trim(),
            message: _messageController.text.trim(),
            audience: _audience,
            sendEmail: _sendEmail,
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
          Text('Post announcement', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          DropdownButtonFormField<AnnouncementAudience>(
            initialValue: _audience,
            decoration: const InputDecoration(labelText: 'Audience'),
            items: _teacherAudiences.map((a) => DropdownMenuItem(value: a, child: Text(a.label))).toList(),
            onChanged: (v) => setState(() => _audience = v ?? _audience),
          ),
          const SizedBox(height: 12),
          TextField(controller: _titleController, decoration: const InputDecoration(labelText: 'Title')),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Also send by email'),
            value: _sendEmail,
            onChanged: (v) => setState(() => _sendEmail = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Post'),
            ),
          ),
        ],
      ),
    );
  }
}
