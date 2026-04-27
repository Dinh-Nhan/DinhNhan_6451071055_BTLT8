import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/category.dart';

class CategoryScreen extends StatefulWidget {
  final VoidCallback? onChanged;

  const CategoryScreen({super.key, this.onChanged});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _dbHelper = DatabaseHelper();
  List<Category> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final cats = await _dbHelper.getAllCategories();
    setState(() {
      _categories = cats;
      _isLoading = false;
    });
  }

  Future<void> _showCategoryDialog({Category? category}) async {
    final controller = TextEditingController(text: category?.name ?? '');
    final isEdit = category != null;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isEdit ? 'Sửa danh mục' : 'Thêm danh mục',
          style: const TextStyle(
              color: Color(0xFFCDD6F4), fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Color(0xFFCDD6F4)),
          decoration: InputDecoration(
            hintText: 'Tên danh mục...',
            hintStyle: const TextStyle(color: Color(0xFF6C7086)),
            filled: true,
            fillColor: const Color(0xFF313244),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFCBA6F7), width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy',
                style: TextStyle(color: Color(0xFF6C7086))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFCBA6F7),
              foregroundColor: const Color(0xFF1E1E2E),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              if (isEdit) {
                await _dbHelper
                    .updateCategory(category.copyWith(name: name));
              } else {
                await _dbHelper.insertCategory(Category(name: name));
              }
              if (ctx.mounted) Navigator.pop(ctx);
              _loadCategories();
              widget.onChanged?.call();
            },
            child: Text(isEdit ? 'Cập nhật' : 'Thêm'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCategory(Category cat) async {
    final count = await _dbHelper.getNoteCountByCategory(cat.id!);

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xóa danh mục',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          count > 0
              ? 'Danh mục "${ cat.name}" có $count ghi chú.\nXóa danh mục sẽ xóa tất cả ghi chú liên quan!'
              : 'Bạn có chắc muốn xóa danh mục "${cat.name}"?',
          style: const TextStyle(color: Color(0xFFCDD6F4)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy',
                style: TextStyle(color: Color(0xFF6C7086))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF38BA8),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _dbHelper.deleteCategory(cat.id!);
      _loadCategories();
      widget.onChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Đã xóa danh mục'),
          backgroundColor: const Color(0xFFF38BA8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  static const _catColors = [
    Color(0xFF89B4FA),
    Color(0xFFCBA6F7),
    Color(0xFFA6E3A1),
    Color(0xFFF9E2AF),
    Color(0xFFEBA0AC),
    Color(0xFF94E2D5),
    Color(0xFFB4BEFE),
    Color(0xFFF38BA8),
  ];

  Color _colorForCategory(int index) =>
      _catColors[index % _catColors.length];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E2E),
        elevation: 0,
        title: const Text(
          'Danh Mục',
          style: TextStyle(
            color: Color(0xFFCDD6F4),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFCBA6F7)))
          : _categories.isEmpty
              ? _buildEmpty()
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: _categories.length,
                  itemBuilder: (_, i) {
                    final cat = _categories[i];
                    final color = _colorForCategory(i);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF313244),
                        borderRadius: BorderRadius.circular(14),
                        border: Border(
                            left: BorderSide(color: color, width: 4)),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.15),
                          child: Icon(Icons.folder_rounded,
                              color: color, size: 22),
                        ),
                        title: Text(
                          cat.name,
                          style: const TextStyle(
                            color: Color(0xFFCDD6F4),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: FutureBuilder<int>(
                          future:
                              _dbHelper.getNoteCountByCategory(cat.id!),
                          builder: (_, snap) => Text(
                            snap.hasData
                                ? '${snap.data} ghi chú'
                                : '...',
                            style: const TextStyle(
                                color: Color(0xFF6C7086), fontSize: 12),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined,
                                  color: Color(0xFF89B4FA), size: 20),
                              onPressed: () =>
                                  _showCategoryDialog(category: cat),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: Color(0xFFF38BA8), size: 20),
                              onPressed: () => _deleteCategory(cat),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(),
        backgroundColor: const Color(0xFFCBA6F7),
        foregroundColor: const Color(0xFF1E1E2E),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm danh mục',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmpty() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFF313244),
                borderRadius: BorderRadius.circular(45),
              ),
              child: const Icon(Icons.folder_open_rounded,
                  size: 45, color: Color(0xFFCBA6F7)),
            ),
            const SizedBox(height: 20),
            const Text('Chưa có danh mục',
                style: TextStyle(
                    color: Color(0xFFCDD6F4),
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Nhấn + để tạo danh mục đầu tiên',
                style: TextStyle(color: Color(0xFF6C7086), fontSize: 13)),
          ],
        ),
      );
}
