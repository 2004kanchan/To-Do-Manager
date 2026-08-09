import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/task_models.dart';
import '../repositories/task_repository.dart';

enum TaskFilter { all, pending, completed, overdue, today }

enum TaskSort { dueDateAsc, dueDateDesc, priorityHighFirst, createdNewest }

/// Central state holder for tasks. Screens read from this via
/// context.watch/read and never touch TaskRepository directly.
class TaskProvider extends ChangeNotifier {
  final TaskRepository _repository = TaskRepository();
  final _uuid = const Uuid();

  String? _userId;
  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  TaskFilter _filter = TaskFilter.all;
  TaskSort _sort = TaskSort.dueDateAsc;
  String _searchQuery = '';
  TaskCategory? _categoryFilter;

  bool get isLoading => _isLoading;
  TaskFilter get filter => _filter;
  TaskSort get sort => _sort;
  String get searchQuery => _searchQuery;
  TaskCategory? get categoryFilter => _categoryFilter;

  /// All tasks, unfiltered — useful for stats/summary widgets.
  List<TaskModel> get allTasks => List.unmodifiable(_tasks);

  int get totalCount => _tasks.length;
  int get completedCount => _tasks.where((t) => t.isCompleted).length;
  int get pendingCount => _tasks.where((t) => !t.isCompleted).length;
  int get overdueCount => _tasks.where((t) => t.isOverdue).length;

  /// Loads tasks for the given user from the repository.
  Future<void> loadTasksForUser(String userId) async {
    _userId = userId;
    _isLoading = true;
    notifyListeners();
    _tasks = await _repository.loadTasks(userId);
    _isLoading = false;
    notifyListeners();
  }

  /// Clears in-memory state, e.g. on logout.
  void clear() {
    _userId = null;
    _tasks = [];
    _filter = TaskFilter.all;
    _searchQuery = '';
    _categoryFilter = null;
    notifyListeners();
  }

  Future<void> _persist() async {
    if (_userId == null) return;
    await _repository.saveTasks(_userId!, _tasks);
  }

  Future<void> addTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required TaskPriority priority,
    required TaskCategory category,
  }) async {
    final task = TaskModel(
      id: _uuid.v4(),
      title: title,
      description: description,
      dueDate: dueDate,
      priority: priority,
      category: category,
    );
    _tasks.add(task);
    await _persist();
    notifyListeners();
  }

  Future<void> updateTask(TaskModel updated) async {
    final index = _tasks.indexWhere((t) => t.id == updated.id);
    if (index == -1) return;
    _tasks[index] = updated;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteTask(String taskId) async {
    _tasks.removeWhere((t) => t.id == taskId);
    await _persist();
    notifyListeners();
  }

  Future<void> toggleCompleted(String taskId) async {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    _tasks[index] =
        _tasks[index].copyWith(isCompleted: !_tasks[index].isCompleted);
    await _persist();
    notifyListeners();
  }

  void setFilter(TaskFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void setSort(TaskSort sort) {
    _sort = sort;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(TaskCategory? category) {
    _categoryFilter = category;
    notifyListeners();
  }

  /// The list screens should actually render: filtered, searched, sorted.
  List<TaskModel> get visibleTasks {
    Iterable<TaskModel> result = _tasks;

    switch (_filter) {
      case TaskFilter.all:
        break;
      case TaskFilter.pending:
        result = result.where((t) => !t.isCompleted);
        break;
      case TaskFilter.completed:
        result = result.where((t) => t.isCompleted);
        break;
      case TaskFilter.overdue:
        result = result.where((t) => t.isOverdue);
        break;
      case TaskFilter.today:
        result = result.where((t) => t.isDueToday);
        break;
    }

    if (_categoryFilter != null) {
      result = result.where((t) => t.category == _categoryFilter);
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((t) =>
      t.title.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q));
    }

    final list = result.toList();

    switch (_sort) {
      case TaskSort.dueDateAsc:
        list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
        break;
      case TaskSort.dueDateDesc:
        list.sort((a, b) => b.dueDate.compareTo(a.dueDate));
        break;
      case TaskSort.priorityHighFirst:
        list.sort((a, b) => b.priority.index.compareTo(a.priority.index));
        break;
      case TaskSort.createdNewest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    return list;
  }
}
