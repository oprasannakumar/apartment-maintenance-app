class MaintenancePayment {
  final String id;
  final String flatId;
  final String flatNumber;
  final String monthKey; // Format: yyyy-MM
  final double amountPaid;
  final bool isPaid;
  final DateTime? paidDate;
  final String paidVia;
  final String notes;

  const MaintenancePayment({
    required this.id,
    required this.flatId,
    required this.flatNumber,
    required this.monthKey,
    required this.amountPaid,
    this.isPaid = false,
    this.paidDate,
    this.paidVia = 'UPI',
    this.notes = '',
  });

  MaintenancePayment copyWith({
    String? id,
    String? flatId,
    String? flatNumber,
    String? monthKey,
    double? amountPaid,
    bool? isPaid,
    DateTime? paidDate,
    String? paidVia,
    String? notes,
  }) {
    return MaintenancePayment(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      flatNumber: flatNumber ?? this.flatNumber,
      monthKey: monthKey ?? this.monthKey,
      amountPaid: amountPaid ?? this.amountPaid,
      isPaid: isPaid ?? this.isPaid,
      paidDate: paidDate ?? this.paidDate,
      paidVia: paidVia ?? this.paidVia,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'flatId': flatId,
        'flatNumber': flatNumber,
        'monthKey': monthKey,
        'amountPaid': amountPaid,
        'isPaid': isPaid,
        'paidDate': paidDate?.toIso8601String(),
        'paidVia': paidVia,
        'notes': notes,
      };

  factory MaintenancePayment.fromJson(Map<String, dynamic> json) =>
      MaintenancePayment(
        id: json['id'] as String,
        flatId: json['flatId'] as String,
        flatNumber: json['flatNumber'] as String,
        monthKey: json['monthKey'] as String,
        amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0,
        isPaid: json['isPaid'] as bool? ?? false,
        paidDate: json['paidDate'] != null
            ? DateTime.tryParse(json['paidDate'] as String)
            : null,
        paidVia: json['paidVia'] as String? ?? 'UPI',
        notes: json['notes'] as String? ?? '',
      );
}
