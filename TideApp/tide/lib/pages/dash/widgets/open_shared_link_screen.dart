import 'package:flutter/material.dart';
import 'package:tide/pages/dash/dash.dart';
import 'package:tide/pages/dash/widgets/shared_task_screen.dart';

class OpenSharedLinkScreen extends StatefulWidget {
  const OpenSharedLinkScreen({super.key});

  @override
  State<OpenSharedLinkScreen> createState() => _OpenSharedLinkScreenState();
}

class _OpenSharedLinkScreenState extends State<OpenSharedLinkScreen> {
  final _controller = TextEditingController();
  String? _error;

  String? _extractShareId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    final segments =
        trimmed.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;

    return segments.last;
  }

  void _openLink() {
    final shareId = _extractShareId(_controller.text);
    if (shareId == null) {
      setState(() => _error = 'Paste a share link or code first.');
      return;
    }
    setState(() => _error = null);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SharedTaskScreen(shareId: shareId),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TideColors.bg,
      appBar: AppBar(
        backgroundColor: TideColors.bg,
        elevation: 0,
        title: const Text('Open a shared task',
            style: TextStyle(color: TideColors.ink)),
        iconTheme: const IconThemeData(color: TideColors.ink),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Got a link from someone? Paste it below to view "
                'their task (read-only).',
                style: TextStyle(color: TideColors.inkMuted),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Paste link or code here',
                  filled: true,
                  fillColor: TideColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  errorText: _error,
                ),
                onSubmitted: (_) => _openLink(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TideColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _openLink,
                  child: const Text('View task',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
