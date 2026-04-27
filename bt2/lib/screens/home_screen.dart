import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/category.dart';
import '../models/note.dart';
import 'note_form_screen.dart';
import 'category_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dbHelper = DatabaseHelper();

  List<Note> _notes = [];
  List<Category> _categories = [];
  Category? _selectedFilter; // null = Tất cả
  bool _isLoading = true;
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);
    final cats = await _dbHelper.getAllCategories();
    final notes = await _dbHelper.getAllNotes(
        categoryId: _selectedFilter?.id);
    setState(() {
      _categories = cats;
      _notes = notes;
      _isLoading = false;
    });
  }

  Future<void> _setFilter(Category? cat) async {
    setState(() => _selectedFilter = cat);
    await _refresh();
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xóa ghi chú',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text('Bạn có chắc muốn xóa "${note.title}"?',
            style: const TextStyle(color: Color(0xFFCDD6F4))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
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
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true && note.id != null) {
      await _dbHelper.deleteNote(note.id!);
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Đã xóa ghi chú'),
          backgroundColor: const Color(0xFFF38BA8),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return DateFormat('HH:mm').format(dt);
    if (diff.inDays == 1) return 'Hôm qua';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  static const _noteColors = [
    Color(0xFF89B4FA),
    Color(0xFFA6E3A1),
    Color(0xFFF9E2AF),
    Color(0xFFCBA6F7),
    Color(0xFFF38BA8),
    Color(0xFF94E2D5),
    Color(0xFFB4BEFE),
    Color(0xFFEBA0AC),
  ];

  Color _accentColor(int index) => _noteColors[index % _noteColors.length];

  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E),
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _buildNotesTab(),
          CategoryScreen(onChanged: _refresh),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF181825),
        indicatorColor: const Color(0xFF313244),
        selectedIndex: _currentTabIndex,
        onDestinationSelected: (i) {
          setState(() => _currentTabIndex = i);
          if (i == 0) _refresh();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.note_outlined, color: Color(0xFF6C7086)),
            selectedIcon: Icon(Icons.note_rounded, color: Color(0xFF89B4FA)),
            label: 'Ghi chú',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined, color: Color(0xFF6C7086)),
            selectedIcon:
                Icon(Icons.folder_rounded, color: Color(0xFFCBA6F7)),
            label: 'Danh mục',
          ),
        ],
      ),
      floatingActionButton: _currentTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const NoteFormScreen()),
                );
                if (result == true) _refresh();
              },
              backgroundColor: const Color(0xFF89B4FA),
              foregroundColor: const Color(0xFF1E1E2E),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Thêm ghi chú',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }

  // ── Notes tab ────────────────────────────────────────────────
  Widget _buildNotesTab() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: const Color(0xFF1E1E2E),
          floating: true,
          snap: true,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ghi Chú',
                style: TextStyle(
                  color: Color(0xFFCDD6F4),
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_notes.length} ghi chú${_selectedFilter != null ? ' trong "${_selectedFilter!.name}"' : ''}',
                style: const TextStyle(
                    color: Color(0xFF6C7086), fontSize: 12),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: _buildFilterBar(),
          ),
        ),
        if (_isLoading)
          const SliverFillRemaining(
            child: Center(
                child: CircularProgressIndicator(color: Color(0xFF89B4FA))),
          )
        else if (_notes.isEmpty)
          SliverFillRemaining(child: _buildEmpty())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _buildNoteCard(_notes[i], i),
                childCount: _notes.length,
              ),
            ),
          ),
      ],
    );
  }

  // ── Filter chips ────────────────────────────────────────────
  Widget _buildFilterBar() {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          // "Tất cả" chip
          _FilterChip(
            label: 'Tất cả',
            selected: _selectedFilter == null,
            onTap: () => _setFilter(null),
            color: const Color(0xFF89B4FA),
          ),
          const SizedBox(width: 8),
          // Category chips
          ..._categories.asMap().entries.map((entry) {
            final color = _noteColors[entry.key % _noteColors.length];
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _FilterChip(
                label: entry.value.name,
                selected: _selectedFilter?.id == entry.value.id,
                onTap: () => _setFilter(entry.value),
                color: color,
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Note card ───────────────────────────────────────────────
  Widget _buildNoteCard(Note note, int index) {
    final color = _accentColor(index);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => NoteFormScreen(note: note)),
            );
            if (result == true) _refresh();
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF313244),
              borderRadius: BorderRadius.circular(16),
              border: Border(left: BorderSide(color: color, width: 4)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.folder_rounded,
                                  color: color, size: 11),
                              const SizedBox(width: 4),
                              Text(
                                note.categoryName ?? 'Không có danh mục',
                                style: TextStyle(
                                    color: color,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Title
                        Text(
                          note.title,
                          style: const TextStyle(
                            color: Color(0xFFCDD6F4),
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        // Content preview
                        Text(
                          note.content.isEmpty
                              ? 'Không có nội dung'
                              : note.content,
                          style: const TextStyle(
                            color: Color(0xFF6C7086),
                            fontSize: 13,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        // Date
                        Row(
                          children: [
                            Icon(Icons.access_time_rounded,
                                size: 11,
                                color: color.withValues(alpha: 0.7)),
                            const SizedBox(width: 4),
                            Text(
                              _formatDate(note.updatedAt),
                              style: TextStyle(
                                  color: color.withValues(alpha: 0.7),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Delete button
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Color(0xFFF38BA8), size: 20),
                    onPressed: () => _deleteNote(note),
                  ),
                ],
              ),
            ),
          ),
        ),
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
              child: const Icon(Icons.note_alt_outlined,
                  size: 45, color: Color(0xFF89B4FA)),
            ),
            const SizedBox(height: 20),
            Text(
              _selectedFilter != null
                  ? 'Không có ghi chú trong\n"${_selectedFilter!.name}"'
                  : 'Chưa có ghi chú nào',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Color(0xFFCDD6F4),
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Nhấn + để tạo ghi chú đầu tiên',
                style: TextStyle(color: Color(0xFF6C7086), fontSize: 13)),
          ],
        ),
      );
}

// ─── Filter Chip Widget ──────────────────────────────────────────
class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : const Color(0xFF313244),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : const Color(0xFF45475A),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF1E1E2E) : const Color(0xFF6C7086),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
