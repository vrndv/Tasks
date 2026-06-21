import 'package:flutter/material.dart';
import 'package:tide/main.dart';

// ── 3. DATA MODEL ───────────────────────────────────
class Task {
  final String title;
  final String priority;
  final String category;
  bool isDone;

  Task({
    required this.title,
    this.priority = 'med',
    this.category = 'Personal',
    this.isDone = false,
  });

  Color get priorityColor {
    if (priority == 'high') return TideColors.priHigh;
    if (priority == 'low') return TideColors.priLow;
    return TideColors.priMed;
  }

  Color get categoryColor {
    if (category == 'Work') return TideColors.catWork;
    if (category == 'Study') return TideColors.catStudy;
    return TideColors.catPersonal;
  }

  // NEW: Convert a Task into a Map for JSON storage
  Map<String, dynamic> toJson() => {
        'title': title,
        'priority': priority,
        'category': category,
        'isDone': isDone,
      };

  // NEW: Create a Task from a JSON Map
  factory Task.fromJson(Map<String, dynamic> json) => Task(
        title: json['title'],
        priority: json['priority'],
        category: json['category'],
        isDone: json['isDone'],
      );
}


class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  const TaskCard({super.key, required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: TideColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TideColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: TideColors.primary, width: 2),
                  color: task.isDone ? TideColors.priLow : Colors.transparent,
                ),
                child: task.isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: task.isDone
                              ? TideColors.inkMuted
                              : TideColors.ink,
                          decoration: task.isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        )),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: task.categoryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        task.category.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: task.categoryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: task.priorityColor)),
            ],
          ),
        ),
      );
}

// ── 6b. ADDTASKSHEET ────────────────────────────────
class AddTaskSheet extends StatefulWidget {
  final void Function(String, String, String) onAdd;
  const AddTaskSheet({super.key, required this.onAdd});
  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _c = TextEditingController();
  String _priority = 'med';
  String _category = 'Personal';

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('New task',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextField(
                  controller: _c,
                  autofocus: true,
                  decoration: InputDecoration(
                      hintText: 'What needs doing?',
                      filled: true,
                      fillColor: TideColors.surface,
                      border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 16),
              const Text('Category',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: TideColors.inkMuted)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: InputDecoration(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: TideColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: TideColors.border),
                  ),
                ),
                items: ['Work', 'Personal', 'Study']
                    .map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat,
                              style: const TextStyle(color: TideColors.ink)),
                        ))
                    .toList(),
                onChanged: (val) => setState(() => _category = val!),
                icon: const Icon(Icons.keyboard_arrow_down,
                    color: TideColors.inkMuted),
              ),
              const SizedBox(height: 16),
              const Text('Priority',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: TideColors.inkMuted)),
              const SizedBox(height: 8),
              Row(
                  children: ['high', 'med', 'low'].map((p) {
                final sel = _priority == p;
                return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                        label: Text(p.toUpperCase()),
                        selected: sel,
                        selectedColor: TideColors.primary,
                        backgroundColor: TideColors.surface,
                        side: BorderSide(
                            color:
                                sel ? TideColors.primary : TideColors.border),
                        labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: sel ? Colors.white : TideColors.inkMuted),
                        onSelected: (_) => setState(() => _priority = p)));
              }).toList()),
              const SizedBox(height: 32),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: TideColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 16)),
                      onPressed: () {
                        widget.onAdd(_c.text, _priority, _category);
                        Navigator.pop(context);
                      },
                      child: const Text('Save Task',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600)))),
            ]),
      );
}
