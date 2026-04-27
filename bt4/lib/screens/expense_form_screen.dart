import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/category.dart';
import '../models/expense.dart';

// Reuse palette constants (duplicated to keep files self-contained)
const _bg      = Color(0xFF0A0F1E);
const _card    = Color(0xFF1A2236);
const _accent  = Color(0xFF6C63FF);
const _accent2 = Color(0xFF00D4AA);
const _textMain = Colors.white;
const _textSub  = Color(0xFF8B95A8);
const _border   = Color(0xFF252D42);

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({
    super.key,
    required this.categories,
    this.expense, // null = add mode, non-null = edit mode
  });

  final List<Category> categories;
  final Expense? expense;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey    = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();

  final _db = DatabaseHelper.instance;

  Category? _selectedCategory;
  bool _saving = false;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _amountCtrl.text = widget.expense!.amount.toStringAsFixed(0);
      _noteCtrl.text   = widget.expense!.note;
      try {
        _selectedCategory = widget.categories
            .firstWhere((c) => c.id == widget.expense!.categoryId);
      } catch (_) {}
    }
    _selectedCategory ??= widget.categories.isNotEmpty ? widget.categories.first : null;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      _showError('Vui lòng chọn danh mục');
      return;
    }

    setState(() => _saving = true);
    final amount = double.parse(_amountCtrl.text.replaceAll(',', ''));
    final note   = _noteCtrl.text.trim();

    if (_isEditing) {
      await _db.updateExpense(widget.expense!.copyWith(
        amount: amount,
        note: note,
        categoryId: _selectedCategory!.id,
      ));
    } else {
      await _db.insertExpense(Expense(
        amount: amount,
        note: note,
        categoryId: _selectedCategory!.id!,
      ));
    }

    if (mounted) Navigator.pop(context, true);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFFDC2626),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _textMain,
        elevation: 0,
        title: Text(
          _isEditing ? 'Sửa chi tiêu' : 'Thêm chi tiêu',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Amount field ─────────────────────────────────────────────
              _SectionLabel(label: 'Số tiền (₫)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                    color: _textMain, fontSize: 22, fontWeight: FontWeight.bold),
                cursorColor: _accent2,
                decoration: _inputDeco(
                  hint: '0',
                  prefixIcon: Icons.attach_money_rounded,
                  prefixColor: _accent2,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Vui lòng nhập số tiền';
                  final parsed = double.tryParse(v);
                  if (parsed == null || parsed <= 0) return 'Số tiền phải lớn hơn 0';
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // ── Category dropdown ─────────────────────────────────────────
              _SectionLabel(label: 'Danh mục'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Category>(
                    value: _selectedCategory,
                    dropdownColor: _card,
                    style: const TextStyle(color: _textMain, fontSize: 15),
                    iconEnabledColor: _textSub,
                    isExpanded: true,
                    hint: const Text('Chọn danh mục',
                        style: TextStyle(color: _textSub)),
                    items: widget.categories.map((c) {
                      return DropdownMenuItem(
                        value: c,
                        child: Text(c.name),
                      );
                    }).toList(),
                    onChanged: (c) => setState(() => _selectedCategory = c),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Note field ────────────────────────────────────────────────
              _SectionLabel(label: 'Ghi chú'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteCtrl,
                maxLines: 3,
                style: const TextStyle(color: _textMain),
                cursorColor: _accent,
                decoration: _inputDeco(
                  hint: 'Mô tả khoản chi tiêu…',
                  prefixIcon: Icons.edit_note_rounded,
                  prefixColor: _accent,
                ),
              ),

              const SizedBox(height: 32),

              // ── Save button ───────────────────────────────────────────────
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(
                          _isEditing ? 'Lưu thay đổi' : 'Thêm chi tiêu',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: const TextStyle(
            color: _textSub, fontSize: 12, fontWeight: FontWeight.w600,
            letterSpacing: 0.5));
  }
}

InputDecoration _inputDeco({
  required String hint,
  required IconData prefixIcon,
  required Color prefixColor,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _textSub),
    filled: true,
    fillColor: _card,
    prefixIcon: Icon(prefixIcon, color: prefixColor, size: 20),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _accent, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  );
}
