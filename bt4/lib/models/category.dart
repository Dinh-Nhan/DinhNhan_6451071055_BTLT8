/// Category model — maps to the `categories` SQLite table.
class Category {
  final int? id;
  final String name;

  const Category({this.id, required this.name});

  Map<String, dynamic> toMap() => {'id': id, 'name': name};

  factory Category.fromMap(Map<String, dynamic> m) =>
      Category(id: m['id'] as int?, name: m['name'] as String);

  Category copyWith({int? id, String? name}) =>
      Category(id: id ?? this.id, name: name ?? this.name);

  @override
  String toString() => name;
}
