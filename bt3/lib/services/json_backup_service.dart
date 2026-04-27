import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/task.dart';

class JsonBackupService {
  static const String _fileName = 'tasks_backup.json';

  /// Returns the backup file located in the external storage / Documents dir.
  Future<File> _backupFile() async {
    final dir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  /// Serialise [tasks] to JSON and write to device storage.
  /// Returns the absolute path of the saved file.
  Future<String> exportTasks(List<Task> tasks) async {
    final file = await _backupFile();
    final jsonList = tasks.map((t) => t.toJson()).toList();
    final encoded = const JsonEncoder.withIndent('  ').convert(jsonList);
    await file.writeAsString(encoded, flush: true);
    return file.path;
  }

  /// Read the JSON backup file and return a list of Tasks.
  /// Returns an empty list if the file does not exist.
  Future<List<Task>> importTasks() async {
    final file = await _backupFile();
    if (!await file.exists()) return [];
    final content = await file.readAsString();
    final List<dynamic> jsonList = json.decode(content) as List<dynamic>;
    return jsonList
        .map((e) => Task.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns the expected backup file path even if the file doesn't exist yet.
  Future<String> backupFilePath() async {
    final file = await _backupFile();
    return file.path;
  }
}
