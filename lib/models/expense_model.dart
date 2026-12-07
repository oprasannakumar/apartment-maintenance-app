import 'package:flutter/material.dart';

enum ExpenseCategory {
  watchmanSalary('Watchman Salary', Icons.security, Color(0xFF1E40AF)),
  electricityBill('Electricity Bill', Icons.bolt, Color(0xFFD97706)),
  liftMaintenance('Lift Maintenance', Icons.elevator, Color(0xFF7C3AED)),
  dieselGenerator('Diesel for Generator', Icons.local_gas_station, Color(0xFFEA580C)),
  waterTanker('Water Tanker / Motor', Icons.water_drop, Color(0xFF0284C7)),
  sweeperCleaning('Sweeper / Cleaning', Icons.cleaning_services, Color(0xFF0D9488)),
  plumbingRepairs('Plumbing & Repairs', Icons.build, Color(0xFF92400E)),
  securityCctv('Security & CCTV', Icons.videocam, Color(0xFF475569)),
  miscellaneous('Miscellaneous', Icons.receipt_long, Color(0xFF64748B));

  final String label;
  final IconData icon;
  final Color color;

  const ExpenseCategory(this.label, this.icon, this.color);

  static ExpenseCategory fromName(String? value) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.name == value || e.label == value,
      orElse: () => ExpenseCategory.miscellaneous,
    );
  }
}

class ExpenseModel {
  final String id;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final DateTime date;
  final String paidTo;
  final String paidVia;
  final String notes;
  final String? exigencyFundId;

  const ExpenseModel({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.paidTo = '',
    this.paidVia = 'UPI',
    this.notes = '',
    this.exigencyFundId,
  });

  ExpenseModel copyWith({
    String? id,
    String? title,
    ExpenseCategory? category,
    double? amount,
    DateTime? date,
    String? paidTo,
    String? paidVia,
    String? notes,
    String? exigencyFundId,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      paidTo: paidTo ?? this.paidTo,
      paidVia: paidVia ?? this.paidVia,
      notes: notes ?? this.notes,
      exigencyFundId: exigencyFundId ?? this.exigencyFundId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'amount': amount,
        'date': date.toIso8601String(),
        'paidTo': paidTo,
        'paidVia': paidVia,
        'notes': notes,
        'exigencyFundId': exigencyFundId,
      };

  factory ExpenseModel.fromJson(Map<String, dynamic> json) => ExpenseModel(
        id: json['id'] as String,
        title: json['title'] as String,
        category: ExpenseCategory.fromName(json['category'] as String?),
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        paidTo: json['paidTo'] as String? ?? '',
        paidVia: json['paidVia'] as String? ?? 'UPI',
        notes: json['notes'] as String? ?? '',
        exigencyFundId: json['exigencyFundId'] as String?,
      );
}
