/// Expense model — maps to the `expenses` SQLite table.
class Expense {
  final int? id;
  final double amount;
  final String note;
  final int categoryId;

  const Expense({
    this.id,
    required this.amount,
    required this.note,
    required this.categoryId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'note': note,
        'categoryId': categoryId,
      };

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as int?,
        amount: (m['amount'] as num).toDouble(),
        note: m['note'] as String,
        categoryId: m['categoryId'] as int,
      );

  Expense copyWith({int? id, double? amount, String? note, int? categoryId}) =>
      Expense(
        id: id ?? this.id,
        amount: amount ?? this.amount,
        note: note ?? this.note,
        categoryId: categoryId ?? this.categoryId,
      );
}
