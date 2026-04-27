import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/category.dart';
import '../models/note.dart';

class NoteFormScreen extends StatefulWidget {
  final Note? note;

  const NoteFormScreen({super.key, this.note});

  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _dbHelper = DatabaseHelper();

  List<Category> _categories = [];
  Category? _selectedCategory;
  bool _isSaving = false;
  bool _isLoadingCats = true;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await _dbHelper.getAllCategories();
    setState(() {
      _categories = cats;
      if (_isEditing) {
        _selectedCategory = cats.firstWhere(
          (c) => c.id == widget.note!.categoryId,
          orElse: () => cats.first,
        );
      } else if (cats.isNotEmpty) {
        _selectedCategory = cats.first;
      }
      _isLoadingCats = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Vui lòng chọn danh mục'),
        backgroundColor: Color(0xFFF38BA8),
      ));
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        final updated = widget.note!.copyWith(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          categoryId: _selectedCategory!.id,
          updatedAt: DateTime.now(),
        );
        await _dbHelper.updateNote(updated);
      } else {
        await _dbHelper.insertNote(Note(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          categoryId: _selectedCategory!.id!,
        ));
      }
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _confirmDiscard() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Thoát không lưu?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('Thay đổi sẽ không được lưu.',
            style: TextStyle(color: Color(0xFFCDD6F4))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại',
                style: TextStyle(color: Color(0xFF89B4FA))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF38BA8),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF1E1E2E),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1E1E2E),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF89B4FA)),
            onPressed: () async {
              if (await _confirmDiscard() && context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(
            _isEditing ? 'Chỉnh sửa ghi chú' : 'Ghi chú mới',
            style: const TextStyle(
                color: Color(0xFFCDD6F4),
                fontWeight: FontWeight.bold,
                fontSize: 20),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _isSaving
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Color(0xFF89B4FA))),
                    )
                  : ElevatedButton.icon(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF89B4FA),
                        foregroundColor: const Color(0xFF1E1E2E),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('Lưu',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
            ),
          ],
        ),
        body: _isLoadingCats
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF89B4FA)))
            : _categories.isEmpty
                ? _buildNoCategoryWarning()
                : _buildForm(),
      ),
    );
  }

  Widget _buildNoCategoryWarning() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.folder_off_rounded,
                color: Color(0xFFF9E2AF), size: 60),
            const SizedBox(height: 16),
            const Text('Chưa có danh mục nào!',
                style: TextStyle(
                    color: Color(0xFFCDD6F4),
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Hãy tạo danh mục trước khi thêm ghi chú.',
                style: TextStyle(color: Color(0xFF6C7086), fontSize: 13)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFCBA6F7),
                foregroundColor: const Color(0xFF1E1E2E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Quay lại',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF45475A)),
        filled: true,
        fillColor: const Color(0xFF313244),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF45475A), width: 1)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF89B4FA), width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFF38BA8), width: 1)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFF38BA8), width: 2)),
        contentPadding: const EdgeInsets.all(16),
      );

  Widget _sectionLabel(String text, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5),
        ),
      );

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Category dropdown ──────────────────────────
            _sectionLabel('Danh mục', const Color(0xFFCBA6F7)),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF313244),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF45475A), width: 1),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Category>(
                  value: _selectedCategory,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF313244),
                  style: const TextStyle(
                      color: Color(0xFFCDD6F4),
                      fontSize: 15,
                      fontWeight: FontWeight.w500),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFFCBA6F7)),
                  items: _categories
                      .map((cat) => DropdownMenuItem(
                            value: cat,
                            child: Row(
                              children: [
                                const Icon(Icons.folder_rounded,
                                    color: Color(0xFFCBA6F7), size: 18),
                                const SizedBox(width: 10),
                                Text(cat.name),
                              ],
                            ),
                          ))
                      .toList(),
                  onChanged: (cat) =>
                      setState(() => _selectedCategory = cat),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Title ─────────────────────────────────────
            _sectionLabel('Tiêu đề', const Color(0xFF89B4FA)),
            TextFormField(
              controller: _titleController,
              style: const TextStyle(
                  color: Color(0xFFCDD6F4),
                  fontSize: 17,
                  fontWeight: FontWeight.w600),
              decoration: _fieldDecoration('Nhập tiêu đề...'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Tiêu đề không được để trống'
                  : null,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                  Text('$currentLength/$maxLength',
                      style: const TextStyle(
                          color: Color(0xFF6C7086), fontSize: 11)),
            ),
            const SizedBox(height: 20),

            // ── Content ───────────────────────────────────
            _sectionLabel('Nội dung', const Color(0xFF89B4FA)),
            TextFormField(
              controller: _contentController,
              style: const TextStyle(
                  color: Color(0xFFCDD6F4), fontSize: 14, height: 1.6),
              decoration: _fieldDecoration('Nhập nội dung ghi chú...'),
              maxLines: 12,
              minLines: 6,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nội dung không được để trống'
                  : null,
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 28),

            // ── Save button ───────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF89B4FA),
                  foregroundColor: const Color(0xFF1E1E2E),
                  disabledBackgroundColor: const Color(0xFF45475A),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFF1E1E2E)))
                    : const Icon(Icons.save_rounded, size: 22),
                label: Text(
                  _isSaving
                      ? 'Đang lưu...'
                      : (_isEditing ? 'Cập nhật' : 'Lưu ghi chú'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
