import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/task_models.dart';
import '../providers/task_provider.dart';
import 'add_task_screen.dart';

/// Read-only detail view for a single task, with actions to edit, delete,
/// or toggle its completion state.
///
/// Looks the task up live from [TaskProvider] by [taskId] on every build,
/// so edits made via [AddTaskScreen] are reflected immediately when the
/// user returns to this screen.
class TaskDetailScreen extends StatelessWidget {
  final String taskId;

  const TaskDetailScreen({super.key, required this.taskId});

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.high:
        return Colors.red.shade400;
      case TaskPriority.medium:
        return Colors.orange.shade400;
      case TaskPriority.low:
        return Colors.green.shade400;
    }
  }

  Future<void> _confirmDelete(BuildContext context, TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be permanently removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<TaskProvider>().deleteTask(task.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskProvider>().allTasks;
    final task = tasks.where((t) => t?.id == taskId).cast<TaskModel?>().firstOrNull;

    if (task == null) {
      // Task was deleted elsewhere (e.g. swipe on home screen) while this
      // screen was still on the stack.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddTaskScreen(existingTask: task),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: () => _confirmDelete(context, task),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Title + completion status
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    decoration:
                    task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _priorityColor(task.priority).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  task.priority.label,
                  style: TextStyle(
                    color: _priorityColor(task.priority),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (task.isOverdue)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18),
                  SizedBox(width: 6),
                  Text('This task is overdue',
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.w600)),
                ],
              ),
            ),

          const Divider(height: 32),

          _detailRow(
            context,
            icon: Icons.calendar_today_outlined,
            label: 'Due Date',
            value: DateFormat('EEEE, MMMM d, yyyy').format(task.dueDate),
          ),
          const SizedBox(height: 16),
          _detailRow(
            context,
            icon: Icons.label_outline,
            label: 'Category',
            value: task.category.label,
          ),
          const SizedBox(height: 16),
          _detailRow(
            context,
            icon: Icons.flag_outlined,
            label: 'Priority',
            value: task.priority.label,
          ),
          const SizedBox(height: 16),
          _detailRow(
            context,
            icon: Icons.access_time,
            label: 'Created',
            value: DateFormat('MMM d, yyyy · h:mm a').format(task.createdAt),
          ),

          const Divider(height: 32),

          Text('Description', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Text(
            task.description.isNotEmpty
                ? task.description
                : 'No description added.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: task.description.isNotEmpty
                  ? theme.textTheme.bodyMedium?.color
                  : theme.hintColor,
              fontStyle: task.description.isNotEmpty
                  ? FontStyle.normal
                  : FontStyle.italic,
            ),
          ),

          const SizedBox(height: 40),

          FilledButton.icon(
            onPressed: () =>
                context.read<TaskProvider>().toggleCompleted(task.id),
            icon: Icon(task.isCompleted
                ? Icons.replay
                : Icons.check_circle_outline),
            label: Text(
                task.isCompleted ? 'Mark as Pending' : 'Mark as Completed'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor:
              task.isCompleted ? Colors.grey.shade600 : Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
      BuildContext context, {
        required IconData icon,
        required String label,
        required String value,
      }) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.hintColor),
        const SizedBox(width: 12),
        Text('$label: ', style: theme.textTheme.bodyMedium
            ?.copyWith(color: theme.hintColor)),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

extension on Object? {
  get id => null;
}

extension _FirstOrNullExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
