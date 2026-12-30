class ExpenseType {
  final int? id;
  final String name;
  final String? translationKey;

  ExpenseType({
    this.id,
    required this.name,
    this.translationKey,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'translationKey': translationKey,
    };
  }

  factory ExpenseType.fromMap(Map<String, dynamic> map) {
    return ExpenseType(
      id: map['id'],
      name: map['name'],
      translationKey: map['translationKey'],
    );
  }

  ExpenseType copyWith({
    int? id,
    String? name,
    String? translationKey,
  }) {
    return ExpenseType(
      id: id ?? this.id,
      name: name ?? this.name,
      translationKey: translationKey ?? this.translationKey,
    );
  }
}