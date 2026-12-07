class ExigencyFlatPayment {
  final String flatId;
  final String flatNumber;
  final bool isPaid;
  final double amountPaid;
  final DateTime? paidDate;
  final String paidVia;

  const ExigencyFlatPayment({
    required this.flatId,
    required this.flatNumber,
    this.isPaid = false,
    this.amountPaid = 0,
    this.paidDate,
    this.paidVia = 'UPI',
  });

  ExigencyFlatPayment copyWith({
    String? flatId,
    String? flatNumber,
    bool? isPaid,
    double? amountPaid,
    DateTime? paidDate,
    String? paidVia,
  }) {
    return ExigencyFlatPayment(
      flatId: flatId ?? this.flatId,
      flatNumber: flatNumber ?? this.flatNumber,
      isPaid: isPaid ?? this.isPaid,
      amountPaid: amountPaid ?? this.amountPaid,
      paidDate: paidDate ?? this.paidDate,
      paidVia: paidVia ?? this.paidVia,
    );
  }

  Map<String, dynamic> toJson() => {
        'flatId': flatId,
        'flatNumber': flatNumber,
        'isPaid': isPaid,
        'amountPaid': amountPaid,
        'paidDate': paidDate?.toIso8601String(),
        'paidVia': paidVia,
      };

  factory ExigencyFlatPayment.fromJson(Map<String, dynamic> json) =>
      ExigencyFlatPayment(
        flatId: json['flatId'] as String,
        flatNumber: json['flatNumber'] as String,
        isPaid: json['isPaid'] as bool? ?? false,
        amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0,
        paidDate: json['paidDate'] != null
            ? DateTime.tryParse(json['paidDate'] as String)
            : null,
        paidVia: json['paidVia'] as String? ?? 'UPI',
      );
}

class ExigencyFund {
  final String id;
  final String title;
  final String description;
  final double amountPerFlat;
  final DateTime createdAt;
  final List<ExigencyFlatPayment> payments;

  const ExigencyFund({
    required this.id,
    required this.title,
    this.description = '',
    required this.amountPerFlat,
    required this.createdAt,
    required this.payments,
  });

  int get totalFlats => payments.length;
  int get paidCount => payments.where((p) => p.isPaid).length;
  double get totalTarget => amountPerFlat * totalFlats;
  double get collectedAmount =>
      payments.where((p) => p.isPaid).fold(0.0, (sum, p) => sum + p.amountPaid);
  double get pendingAmount => totalTarget - collectedAmount;
  double get progress => totalFlats == 0 ? 0 : paidCount / totalFlats;

  ExigencyFund copyWith({
    String? id,
    String? title,
    String? description,
    double? amountPerFlat,
    DateTime? createdAt,
    List<ExigencyFlatPayment>? payments,
  }) {
    return ExigencyFund(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      amountPerFlat: amountPerFlat ?? this.amountPerFlat,
      createdAt: createdAt ?? this.createdAt,
      payments: payments ?? this.payments,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'amountPerFlat': amountPerFlat,
        'createdAt': createdAt.toIso8601String(),
        'payments': payments.map((p) => p.toJson()).toList(),
      };

  factory ExigencyFund.fromJson(Map<String, dynamic> json) => ExigencyFund(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        amountPerFlat: (json['amountPerFlat'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        payments: (json['payments'] as List<dynamic>? ?? [])
            .map((e) => ExigencyFlatPayment.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
