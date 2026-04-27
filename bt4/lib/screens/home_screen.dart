import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/category.dart';
import '../models/expense.dart';
import 'expense_form_screen.dart';

/// Shared currency formatter (Vietnamese Dong).
final _vnd = NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);

String formatVND(double amount) => _vnd.format(amount);

// ── Colour palette ────────────────────────────────────────────────────────────
const _bg        = Color(0xFF0A0F1E);
const _surface   = Color(0xFF131929);
const _card      = Color(0xFF1A2236);
const _accent    = Color(0xFF6C63FF);
const _accent2   = Color(0xFF00D4AA);
const _textMain  = Colors.white;
const _textSub   = Color(0xFF8B95A8);
const _border    = Color(0xFF252D42);

// Category icon map (index → icon + colour)
final _catMeta = [
  (icon: Icons.restaurant_rounded,    color: const Color(0xFFFF6B6B)),
  (icon: Icons.directions_car_rounded, color: const Color(0xFF4ECDC4)),
  (icon: Icons.shopping_bag_rounded,  color: const Color(0xFFFFE66D)),
  (icon: Icons.sports_esports_rounded, color: const Color(0xFFA29BFE)),
  (icon: Icons.favorite_rounded,      color: const Color(0xFFFF7675)),
  (icon: Icons.more_horiz_rounded,    color: const Color(0xFF74B9FF)),
];

({IconData icon, Color color}) catMeta(int index) =>
    _catMeta[index % _catMeta.length];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseHelper.instance;

  List<Category>  _categories  = [];
  List<Expense>   _expenses    = [];
  Map<int, double> _totals     = {};
  double          _grandTotal  = 0;
  bool            _loading     = true;
  int             _tab         = 0; // 0 = Expenses, 1 = Summary

  late final TabController _tabCtrl;

  // Optional category filter
  int? _filterCatId;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this)
      ..addListener(() => setState(() => _tab = _tabCtrl.index));
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  // ── Data ─────────────────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() => _loading = true);
    final cats   = await _db.getAllCategories();
    final exps   = _filterCatId == null
        ? await _db.getAllExpenses()
        : await _db.getExpensesByCategory(_filterCatId!);
    final totals = await _db.getTotalByCategory();
    final grand  = await _db.getGrandTotal();
    if (mounted) {
      setState(() {
        _categories = cats;
        _expenses   = exps;
        _totals     = totals;
        _grandTotal = grand;
        _loading    = false;
      });
    }
  }

  Category? _catById(int id) {
    try { return _categories.firstWhere((c) => c.id == id); }
    catch (_) { return null; }
  }

  int _catIndex(int catId) {
    final idx = _categories.indexWhere((c) => c.id == catId);
    return idx < 0 ? 0 : idx;
  }

  // ── Navigation ────────────────────────────────────────────────────────────────

  Future<void> _openForm({Expense? expense}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseFormScreen(
          categories: _categories,
          expense: expense,
        ),
      ),
    );
    if (result == true) await _load();
  }

  Future<void> _deleteExpense(int id) async {
    final confirm = await _confirmDelete(context);
    if (!confirm) return;
    await _db.deleteExpense(id);
    await _load();
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            backgroundColor: _bg,
            expandedHeight: 160,
            pinned: true,
            floating: false,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 56),
              title: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Chi Tiêu',
                      style: TextStyle(
                          color: _textMain,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5)),
                  Text('Tổng: ${formatVND(_grandTotal)}',
                      style: const TextStyle(
                          color: _accent2, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              background: _HeaderBackground(grandTotal: _grandTotal),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              labelColor: _accent2,
              unselectedLabelColor: _textSub,
              indicatorColor: _accent2,
              indicatorSize: TabBarIndicatorSize.label,
              tabs: const [
                Tab(text: 'Danh sách'),
                Tab(text: 'Theo danh mục'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _ExpenseListTab(
              loading: _loading,
              expenses: _expenses,
              categories: _categories,
              filterCatId: _filterCatId,
              catIndex: _catIndex,
              catById: _catById,
              onEdit: (e) => _openForm(expense: e),
              onDelete: (id) => _deleteExpense(id),
              onFilterChange: (id) {
                setState(() => _filterCatId = id);
                _load();
              },
            ),
            _SummaryTab(
              loading: _loading,
              categories: _categories,
              totals: _totals,
              grandTotal: _grandTotal,
              catIndex: _catIndex,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm chi tiêu', style: TextStyle(fontWeight: FontWeight.w600)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

// ── Header background widget ──────────────────────────────────────────────────

class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground({required this.grandTotal});
  final double grandTotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1060), Color(0xFF0A0F1E)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accent.withOpacity(0.12),
              ),
            ),
          ),
          Positioned(
            right: 40,
            top: 20,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accent2.withOpacity(0.10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Expense List Tab ──────────────────────────────────────────────────────────

class _ExpenseListTab extends StatelessWidget {
  const _ExpenseListTab({
    required this.loading,
    required this.expenses,
    required this.categories,
    required this.filterCatId,
    required this.catIndex,
    required this.catById,
    required this.onEdit,
    required this.onDelete,
    required this.onFilterChange,
  });

  final bool loading;
  final List<Expense> expenses;
  final List<Category> categories;
  final int? filterCatId;
  final int Function(int) catIndex;
  final Category? Function(int) catById;
  final void Function(Expense) onEdit;
  final void Function(int) onDelete;
  final void Function(int?) onFilterChange;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: _accent));
    }
    return Column(
      children: [
        // Category filter chips
        if (categories.isNotEmpty)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                _FilterChip(
                  label: 'Tất cả',
                  selected: filterCatId == null,
                  onTap: () => onFilterChange(null),
                  color: _accent,
                ),
                ...categories.map((c) {
                  final idx = catIndex(c.id!);
                  final meta = catMeta(idx);
                  return _FilterChip(
                    label: c.name,
                    selected: filterCatId == c.id,
                    onTap: () => onFilterChange(c.id),
                    color: meta.color,
                  );
                }),
              ],
            ),
          ),

        // Expense list
        Expanded(
          child: expenses.isEmpty
              ? _EmptyState(
                  icon: Icons.receipt_long_rounded,
                  message: filterCatId == null
                      ? 'Chưa có chi tiêu nào.\nNhấn nút + để thêm.'
                      : 'Không có chi tiêu\ntrong danh mục này.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: expenses.length,
                  itemBuilder: (_, i) {
                    final e = expenses[i];
                    final cat = catById(e.categoryId);
                    final idx = cat == null ? 0 : catIndex(cat.id!);
                    final meta = catMeta(idx);
                    return _ExpenseCard(
                      expense: e,
                      category: cat,
                      icon: meta.icon,
                      color: meta.color,
                      onEdit: () => onEdit(e),
                      onDelete: () => onDelete(e.id!),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ── Summary Tab ───────────────────────────────────────────────────────────────

class _SummaryTab extends StatelessWidget {
  const _SummaryTab({
    required this.loading,
    required this.categories,
    required this.totals,
    required this.grandTotal,
    required this.catIndex,
  });

  final bool loading;
  final List<Category> categories;
  final Map<int, double> totals;
  final double grandTotal;
  final int Function(int) catIndex;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: _accent));
    }
    if (totals.isEmpty) {
      return const _EmptyState(
        icon: Icons.pie_chart_outline_rounded,
        message: 'Chưa có dữ liệu.\nThêm chi tiêu để xem thống kê.',
      );
    }

    final sorted = categories
        .where((c) => totals.containsKey(c.id))
        .toList()
      ..sort((a, b) =>
          (totals[b.id!] ?? 0).compareTo(totals[a.id!] ?? 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Total card
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF00D4AA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(Icons.account_balance_wallet_rounded,
                  color: Colors.white, size: 32),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tổng chi tiêu',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  Text(formatVND(grandTotal),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),

        // Per-category rows
        ...sorted.map((cat) {
          final total    = totals[cat.id!] ?? 0;
          final pct      = grandTotal > 0 ? total / grandTotal : 0.0;
          final idx      = catIndex(cat.id!);
          final meta     = catMeta(idx);
          return _SummaryCard(
            category: cat,
            total: total,
            percentage: pct,
            icon: meta.icon,
            color: meta.color,
          );
        }),
      ],
    );
  }
}

// ── Reusable widgets ──────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.color,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color : _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : _border,
          ),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : _textSub,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({
    required this.expense,
    required this.category,
    required this.icon,
    required this.color,
    required this.onEdit,
    required this.onDelete,
  });

  final Expense expense;
  final Category? category;
  final IconData icon;
  final Color color;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: _card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _border),
      ),
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          expense.note.isEmpty ? '(Không có ghi chú)' : expense.note,
          style: const TextStyle(color: _textMain, fontWeight: FontWeight.w500, fontSize: 15),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            category?.name ?? 'Không rõ',
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(formatVND(expense.amount),
                    style: const TextStyle(
                        color: _accent2, fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              color: _card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              icon: const Icon(Icons.more_vert_rounded, color: _textSub, size: 20),
              onSelected: (v) {
                if (v == 'edit') onEdit();
                if (v == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    Icon(Icons.edit_rounded, size: 18, color: _accent),
                    SizedBox(width: 10),
                    Text('Sửa', style: TextStyle(color: _textMain)),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFFF6B6B)),
                    SizedBox(width: 10),
                    Text('Xóa', style: TextStyle(color: _textMain)),
                  ]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.category,
    required this.total,
    required this.percentage,
    required this.icon,
    required this.color,
  });

  final Category category;
  final double total;
  final double percentage;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: _card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _border),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(category.name,
                          style: const TextStyle(
                              color: _textMain, fontWeight: FontWeight.w600, fontSize: 14)),
                      Text('${(percentage * 100).toStringAsFixed(1)}% tổng chi tiêu',
                          style: const TextStyle(color: _textSub, fontSize: 12)),
                    ],
                  ),
                ),
                Text(formatVND(total),
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage,
                minHeight: 6,
                backgroundColor: _border,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _card,
              shape: BoxShape.circle,
              border: Border.all(color: _border, width: 2),
            ),
            child: Icon(icon, size: 48, color: _accent),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _textSub, fontSize: 14, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ── Helper ────────────────────────────────────────────────────────────────────

Future<bool> _confirmDelete(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: _card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Xác nhận xóa', style: TextStyle(color: _textMain)),
      content: const Text('Bạn có chắc muốn xóa khoản chi tiêu này?',
          style: TextStyle(color: _textSub)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Huỷ', style: TextStyle(color: _textSub)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Xóa'),
        ),
      ],
    ),
  );
  return result ?? false;
}
