import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tide/pages/dash/widgets/open_shared_link_screen.dart';
import 'package:tide/services/db.dart';


class TideColors {
  static const ink = Color(0xFF17150F);
  static const inkMuted = Color(0xFF6E665B);
  static const card = Color(0xFFFFFFFF);
  static const primary = Color(0xFFC07A1E);
  static const bg = Color(0xFFFAF8F5);
}

// Set this to wherever the app is actually hosted / deep-linked from.
const String kShareBaseUrl = 'https://tideapp.com/shared';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    taskService.registerFcmToken();
  }

  void _openSheet(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: TideColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => AddTaskSheet(onAdd: (title, priority, dueAt) {
          if (title.trim().isNotEmpty) {
            taskService.add(title.trim(), priority,
                dueAt: dueAt);  // writes to Firestore
          }
        }),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TideColors.bg,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openSheet(context),
        backgroundColor: TideColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: taskService.watch(),   // live list
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data?.docs ?? [];
            final remaining =
                docs.where((d) => d['isDone'] == false).length;
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Good evening 👋',
                          style: TextStyle(
                              fontSize: 14, color: TideColors.inkMuted)),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.link,
                                color: TideColors.inkMuted),
                            tooltip: 'Open a shared link',
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const OpenSharedLinkScreen(),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.logout,
                                color: TideColors.inkMuted),
                            onPressed: () => FirebaseAuth.instance.signOut(),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Text('Today',
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: TideColors.ink)),
                  Text('$remaining tasks remaining',
                      style: const TextStyle(color: TideColors.inkMuted)),
                  const SizedBox(height: 24),
                  Expanded(
                    child: docs.isEmpty
                        ? const Center(
                            child: Text('No tasks yet! Add one below.',
                                style: TextStyle(color: TideColors.inkMuted)))
                        : ListView.builder(
                            itemCount: docs.length,
                            itemBuilder: (context, i) {
                              final doc = docs[i];
                              return TaskCard(
                                title: doc['title'] ?? '',
                                priority: doc['priority'] ?? 'med',
                                isDone: doc['isDone'] ?? false,
                                dueAt: doc.data() is Map &&
                                        (doc.data() as Map)
                                            .containsKey('dueAt') &&
                                        doc['dueAt'] != null
                                    ? (doc['dueAt'] as Timestamp).toDate()
                                    : null,
                                shareId: doc.data() is Map &&
                                        (doc.data() as Map)
                                            .containsKey('shareId')
                                    ? doc['shareId'] as String?
                                    : null,
                                onTap: () => taskService.toggleDone(
                                    doc.id, doc['isDone'] ?? false),
                                onShare: () =>
                                    _openShareDialog(context, doc.id),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openShareDialog(BuildContext context, String taskId) {
    showDialog(
      context: context,
      builder: (_) => ShareTaskDialog(taskId: taskId),
    );
  }
}

class TaskCard extends StatelessWidget {
  final String title, priority;
  final bool isDone;
  final String? shareId;
  final DateTime? dueAt;
  final VoidCallback onTap;
  final VoidCallback onShare;
  const TaskCard({
    super.key,
    required this.title,
    required this.priority,
    required this.isDone,
    required this.onTap,
    required this.onShare,
    this.shareId,
    this.dueAt,
  });

  Color get _dot => priority == 'high'
      ? const Color(0xFFC0492E)
      : priority == 'low'
          ? const Color(0xFF5E8C5A)
          : const Color(0xFFC07A1E);

  bool get _isOverdue =>
      !isDone && dueAt != null && dueAt!.isBefore(DateTime.now());

  String _formatDue(DateTime d) {
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${d.month}/${d.day} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final bool isShared = shareId != null;
    return Card(
      color: TideColors.card,
      child: ListTile(
        onTap: onTap,
        leading: Container(width: 11, height: 11,
            decoration: BoxDecoration(color: _dot, shape: BoxShape.circle)),
        title: Text(title,
            style: TextStyle(
                decoration: isDone ? TextDecoration.lineThrough : null)),
        subtitle: dueAt == null
            ? null
            : Text(
                _isOverdue ? 'Overdue · ${_formatDue(dueAt!)}'
                           : 'Due ${_formatDue(dueAt!)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: _isOverdue ? FontWeight.bold : FontWeight.normal,
                  color: _isOverdue
                      ? const Color(0xFFC0492E)
                      : TideColors.inkMuted,
                ),
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isShared)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.link, size: 16, color: TideColors.primary),
              ),
            IconButton(
              icon: const Icon(Icons.ios_share, size: 20,
                  color: TideColors.inkMuted),
              tooltip: 'Share read-only link',
              onPressed: onShare,
            ),
            Icon(
                isDone ? Icons.check_circle : Icons.circle_outlined,
                color: isDone ? TideColors.primary : TideColors.inkMuted),
          ],
        ),
      ),
    );
  }
}

class ShareTaskDialog extends StatefulWidget {
  final String taskId;
  const ShareTaskDialog({super.key, required this.taskId});

  @override
  State<ShareTaskDialog> createState() => _ShareTaskDialogState();
}

class _ShareTaskDialogState extends State<ShareTaskDialog> {
  String? _shareId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _createOrFetchLink();
  }

  Future<void> _createOrFetchLink() async {
    try {
      final id = await taskService.createShareLink(widget.taskId);
      setState(() {
        _shareId = id;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _revoke() async {
    if (_shareId == null) return;
    await taskService.revokeShareLink(widget.taskId, _shareId!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final link = _shareId == null ? null : '$kShareBaseUrl/$_shareId';

    return AlertDialog(
      backgroundColor: TideColors.card,
      title: const Text('Share task'),
      content: _loading
          ? const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator()),
            )
          : _error != null
              ? Text(_error!, style: const TextStyle(color: Colors.red))
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Anyone with this code can view this task, '
                      "but not edit or complete it. They'll need to "
                      "paste it into Tide's \"Open a shared link\" "
                      'screen to see it.',
                      style: TextStyle(
                          fontSize: 13, color: TideColors.inkMuted),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: TideColors.bg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(link ?? '',
                                style: const TextStyle(fontSize: 12)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 18),
                            onPressed: link == null
                                ? null
                                : () {
                                    Clipboard.setData(
                                        ClipboardData(text: link));
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(const SnackBar(
                                            content:
                                                Text('Link copied')));
                                  },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
      actions: [
        if (!_loading && _error == null)
          TextButton(
            onPressed: _revoke,
            child: const Text('Revoke link',
                style: TextStyle(color: Color(0xFFC0492E))),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class AddTaskSheet extends StatefulWidget {
  final void Function(String title, String priority, DateTime? dueAt) onAdd;
  const AddTaskSheet({super.key, required this.onAdd});
  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _c = TextEditingController();
  String _priority = 'med';
  DateTime? _dueAt;

  Future<void> _pickDueDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (!mounted) return;

    setState(() {
      _dueAt = DateTime(
        date.year, date.month, date.day,
        time?.hour ?? 23, time?.minute ?? 59,
      );
    });
  }

  String _formatDue(DateTime d) {
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${d.month}/${d.day} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _c,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'What needs doing?'),
          ),
          const SizedBox(height: 12),
          Row(
            children: ['high', 'med', 'low'].map((p) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(p),
                  selected: _priority == p,
                  onSelected: (_) => setState(() => _priority = p),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDueDate,
                  icon: const Icon(Icons.event, size: 18),
                  label: Text(_dueAt == null
                      ? 'Set due date (optional)'
                      : 'Due ${_formatDue(_dueAt!)}'),
                ),
              ),
              if (_dueAt != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Clear due date',
                  onPressed: () => setState(() => _dueAt = null),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onAdd(_c.text, _priority, _dueAt);
                Navigator.pop(context);
              },
              child: const Text('Add task'),
            ),
          ),
        ],
      ),
    );
  }
}
