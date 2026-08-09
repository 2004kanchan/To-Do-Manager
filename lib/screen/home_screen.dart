import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task_models.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';
import 'task_detail_screen.dart';
import 'login_screen.dart';

/// The main landing screen after login.
///
/// Contains:
///  - An app bar with a search field toggle and logout action.
///  - A stats summary row (total / pending / completed / overdue).
///  - Horizontally scrollable filter chips (All, Pending, Completed,
///    Overdue, Today) and a category dropdown filter.
///  - A sort menu (due date asc/desc, priority, newest).
///  - A scrollable, swipe-to-delete list of [TaskCard]s.
///  - An empty state when there are no matching tasks.
///  - A FAB that opens [AddTaskScreen].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isSearching = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can log back in anytime with your account.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<TaskProvider>().clear();
      await context.read<AuthProvider>().logout();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  String _sortLabel(TaskSort sort) {
    switch (sort) {
      case TaskSort.dueDateAsc:
        return 'Due date (soonest first)';
      case TaskSort.dueDateDesc:
        return 'Due date (latest first)';
      case TaskSort.priorityHighFirst:
        return 'Priority (high first)';
      case TaskSort.createdNewest:
        return 'Recently added';
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search tasks...',
            border: InputBorder.none,
          ),
          onChanged: (value) =>
              context.read<TaskProvider>().setSearchQuery(value),
        )
            : const Text('My Tasks'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  context.read<TaskProvider>().setSearchQuery('');
                }
              });
            },
          ),
          PopupMenuButton<TaskSort>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort tasks',
            onSelected: (sort) =>
                context.read<TaskProvider>().setSort(sort),
            itemBuilder: (context) => TaskSort.values
                .map((s) => PopupMenuItem(
              value: s,
              child: Row(
                children: [
                  if (taskProvider.sort == s)
                    const Icon(Icons.check, size: 18)
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 8),
                  Text(_sortLabel(s)),
                ],
              ),
            ))
                .toList(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatsRow(context, taskProvider, theme),
          _buildFilterChips(context, taskProvider),
          _buildCategoryFilter(context, taskProvider),
          const Divider(height: 1),
          Expanded(
            child: taskProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildTaskList(context, taskProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddTaskScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
    );
  }

  Widget _buildStatsRow(
      BuildContext context, TaskProvider provider, ThemeData theme) {
    Widget stat(String label, int value, Color color) {
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text('$value',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(color: color, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(label,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.hintColor)),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        children: [
          stat('Total', provider.totalCount, theme.colorScheme.primary),
          stat('Pending', provider.pendingCount, Colors.orange),
          stat('Done', provider.completedCount, Colors.green),
          stat('Overdue', provider.overdueCount, Colors.red),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, TaskProvider provider) {
    final filters = {
      TaskFilter.all: 'All',
      TaskFilter.pending: 'Pending',
      TaskFilter.completed: 'Completed',
      TaskFilter.today: 'Today',
      TaskFilter.overdue: 'Overdue',
    };

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: filters.entries.map((entry) {
          final selected = provider.filter == entry.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.value),
              selected: selected,
              onSelected: (_) =>
                  context.read<TaskProvider>().setFilter(entry.key),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context, TaskProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          const Icon(Icons.filter_alt_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<TaskCategory?>(
                isExpanded: true,
                value: provider.categoryFilter,
                hint: const Text('All categories'),
                items: [
                  const DropdownMenuItem<TaskCategory?>(
                    value: null,
                    child: Text('All categories'),
                  ),
                  ...TaskCategory.values.map(
                        (c) => DropdownMenuItem<TaskCategory?>(
                      value: c,
                      child: Text(c.label),
                    ),
                  ),
                ],
                onChanged: (value) =>
                    context.read<TaskProvider>().setCategoryFilter(value),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(BuildContext context, TaskProvider provider) {
    final tasks = provider.visibleTasks;

    if (tasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.task_alt, size: 64, color: Theme.of(context).hintColor),
              const SizedBox(height: 16),
              Text(
                provider.searchQuery.isNotEmpty
                    ? 'No tasks match your search'
                    : 'No tasks here yet',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Tap "New Task" to add one.',
                style: TextStyle(color: Theme.of(context).hintColor),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final auth = context.read<AuthProvider>();
        if (auth.currentUserEmail != null) {
          await context
              .read<TaskProvider>()
              .loadTasksForUser(auth.currentUserEmail!);
        }
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return TaskCard(
            task: task,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TaskDetailScreen(taskId: task.id),
                ),
              );
            },
            onToggle: () =>
                context.read<TaskProvider>().toggleCompleted(task.id),
            onDelete: () => context.read<TaskProvider>().deleteTask(task.id),
          );
        },
      ),
    );
  }
}
