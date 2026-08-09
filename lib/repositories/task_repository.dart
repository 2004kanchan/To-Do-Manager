import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_models.dart';

/// Handles reading/writing tasks to local device storage.
///
/// This uses SharedPreferences (JSON-encoded list) for simplicity, so the
/// app works fully offline out of the box. Swap this class's internals for
/// Firestore / REST calls later without touching the rest of the app, since
/// TaskProvider only depends on this repository's public API.
class TaskRepository {
  static const _storageKeyPrefix = 'tasks_for_user_';

  String _keyFor(String userId) => '$_storageKeyPrefix$userId';

  Future<List<TaskModel>> loadTasks(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(userId));
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTasks(String userId, List<TaskModel> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await prefs.setString(_keyFor(userId), encoded);
  }
}
