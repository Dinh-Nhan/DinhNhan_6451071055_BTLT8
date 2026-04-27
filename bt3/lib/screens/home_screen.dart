import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/task.dart';
import '../services/json_backup_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseHelper.instance;
  final _backup = JsonBackupService();
  final _titleController = TextEditingController();

  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  // ── Data helpers ─────────────────────────────────────────────────────────────

  Future<void> _loadTasks() async {
    setState(() => _loading = true);
    final tasks = await _db.getAllTasks();
    if (mounted) setState(() { _tasks = tasks; _loading = false; });
  }

  Future<void> _addTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    await _db.insertTask(Task(title: title));
    _titleController.clear();
    await _loadTasks();
  }

  Future<void> _toggleDone(Task task) async {
    await _db.updateTask(task.copyWith(isDone: !task.isDone));
    await _loadTasks();
  }

  Future<void> _deleteTask(int id) async {
    await _db.deleteTask(id);
    await _loadTasks();
  }

  // ── Export / Import ──────────────────────────────────────────────────────────

  Future<void> _exportJson() async {
    try {
      final path = await _backup.exportTasks(_tasks);
      if (!mounted) return;
      _showSnack('✅ Exported to:\n$path', success: true);
    } catch (e) {
      if (mounted) _showSnack('❌ Export failed: $e', success: false);
    }
  }

  Future<void> _importJson() async {
    try {
      final imported = await _backup.importTasks();
      if (imported.isEmpty) {
        if (mounted) _showSnack('⚠️ Backup file not found or empty.', success: false);
        return;
      }

      // Confirm overwrite
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1E2235),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Import Tasks', style: TextStyle(color: Colors.white)),
          content: Text(
            'This will replace all ${_tasks.length} current task(s) with '
            '${imported.length} imported task(s).\n\nContinue?',
            style: const TextStyle(color: Color(0xFFB0B8D1)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: Color(0xFFB0B8D1))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      await _db.deleteAllTasks();
      await _db.insertAll(imported);
      await _loadTasks();
      if (mounted) _showSnack('✅ Imported ${imported.length} task(s).', success: true);
    } catch (e) {
      if (mounted) _showSnack('❌ Import failed: $e', success: false);
    }
  }

  void _showSnack(String message, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: success ? const Color(0xFF059669) : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ── Add-task dialog ──────────────────────────────────────────────────────────

  void _showAddDialog() {
    _titleController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2235),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('New Task', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _titleController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          cursorColor: const Color(0xFF7C3AED),
          decoration: InputDecoration(
            hintText: 'Enter task title…',
            hintStyle: const TextStyle(color: Color(0xFF6B7280)),
            filled: true,
            fillColor: const Color(0xFF0D1117),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          onSubmitted: (_) { Navigator.pop(ctx); _addTask(); },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFFB0B8D1))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () { Navigator.pop(ctx); _addTask(); },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final done   = _tasks.where((t) => t.isDone).length;
    final total  = _tasks.length;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Tasks',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              '$done of $total completed',
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
          ],
        ),
        actions: [
          _ActionButton(
            icon: Icons.upload_rounded,
            label: 'Export',
            color: const Color(0xFF059669),
            onPressed: _tasks.isEmpty ? null : _exportJson,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            icon: Icons.download_rounded,
            label: 'Import',
            color: const Color(0xFF2563EB),
            onPressed: _importJson,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          // ── Progress bar ──────────────────────────────────────────────────
          if (total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: done / total,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF1E2235),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
                ),
              ),
            ),

          // ── Task list ─────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED)))
                : _tasks.isEmpty
                    ? _EmptyState(onAdd: _showAddDialog)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        itemCount: _tasks.length,
                        itemBuilder: (_, i) => _TaskCard(
                          task: _tasks[i],
                          onToggle: () => _toggleDone(_tasks[i]),
                          onDelete: () => _deleteTask(_tasks[i].id!),
                        ),
                      ),
          ),
        ],
      ),

      // ── FAB ───────────────────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Task', style: TextStyle(fontWeight: FontWeight.w600)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

// ── Reusable sub-widgets ──────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(onPressed == null ? 0.3 : 1),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 0,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2235),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: task.isDone
              ? const Color(0xFF059669).withOpacity(0.4)
              : const Color(0xFF2D3454),
        ),
      ),
      child: CheckboxListTile(
        value: task.isDone,
        onChanged: (_) => onToggle(),
        activeColor: const Color(0xFF7C3AED),
        checkColor: Colors.white,
        checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text(
          task.title,
          style: TextStyle(
            color: task.isDone ? const Color(0xFF6B7280) : Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 15,
            decoration: task.isDone ? TextDecoration.lineThrough : null,
            decorationColor: const Color(0xFF6B7280),
          ),
        ),
        secondary: IconButton(
          icon: const Icon(Icons.delete_outline_rounded, size: 20),
          color: const Color(0xFF6B7280),
          onPressed: onDelete,
          tooltip: 'Delete task',
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2235),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2D3454), width: 2),
            ),
            child: const Icon(Icons.checklist_rounded, size: 56, color: Color(0xFF7C3AED)),
          ),
          const SizedBox(height: 20),
          const Text(
            'No tasks yet!',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap the button below to add your first task.',
            style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Task'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}
