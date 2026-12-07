class ImportantContact {
  final String id;
  final String name;
  final String category;
  final String phone;
  final String notes;

  const ImportantContact({
    required this.id,
    required this.name,
    required this.category,
    required this.phone,
    this.notes = '',
  });

  ImportantContact copyWith({
    String? id,
    String? name,
    String? category,
    String? phone,
    String? notes,
  }) {
    return ImportantContact(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'phone': phone,
        'notes': notes,
      };

  factory ImportantContact.fromJson(Map<String, dynamic> json) =>
      ImportantContact(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        category: json['category'] as String? ?? 'Other',
        phone: json['phone'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
      );
}
