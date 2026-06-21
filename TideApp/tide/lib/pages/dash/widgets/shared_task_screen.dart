import 'package:flutter/material.dart';
import 'package:tide/pages/dash/dash.dart';
import 'package:tide/services/db.dart';


class SharedTaskScreen extends StatefulWidget {
  final String shareId;
  const SharedTaskScreen({super.key, required this.shareId});

  @override
  State<SharedTaskScreen> createState() => _SharedTaskScreenState();
}

class _SharedTaskScreenState extends State<SharedTaskScreen> {
  late Future<SharedTaskView> _future;

  @override
  void initState() {
    super.initState();
    _future = taskService.fetchSharedTask(widget.shareId);
  }

  Color _dotColor(String priority) => priority == 'high'
      ? const Color(0xFFC0492E)
      : priority == 'low'
          ? const Color(0xFF5E8C5A)
          : const Color(0xFFC07A1E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TideColors.bg,
      appBar: AppBar(
        backgroundColor: TideColors.bg,
        elevation: 0,
        title: const Text('Shared task',
            style: TextStyle(color: TideColors.ink)),
        iconTheme: const IconThemeData(color: TideColors.ink),
      ),
      body: SafeArea(
        child: FutureBuilder<SharedTaskView>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    snapshot.error.toString().replaceFirst(
                        'StateError: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: TideColors.inkMuted),
                  ),
                ),
              );
            }

            final task = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: TideColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.visibility, size: 14,
                            color: TideColors.primary),
                        SizedBox(width: 6),
                        Text('View only',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: TideColors.primary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: TideColors.card,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                                color: _dotColor(task.priority),
                                shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: TideColors.ink,
                                decoration: task.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          Icon(
                            task.isDone
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: task.isDone
                                ? TideColors.primary
                                : TideColors.inkMuted,
                          ),
                        ],
                      ),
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
}
