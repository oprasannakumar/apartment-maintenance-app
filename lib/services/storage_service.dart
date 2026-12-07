import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/exigency_model.dart';
import '../models/expense_model.dart';
import '../models/flat_model.dart';
import '../models/important_contact.dart';
import '../models/maintenance_payment.dart';

class StorageService {
  static const String _settingsKey = 'app_settings';
  static const String _flatsKey = 'flats_list';
  static const String _paymentsKey = 'maintenance_payments';
  static const String _expensesKey = 'expenses_list';
  static const String _exigencyKey = 'exigency_funds';
  static const String _contactsKey = 'important_contacts';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<List<FlatModel>> loadFlats() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_flatsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => FlatModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFlats(List<FlatModel> flats) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _flatsKey,
      jsonEncode(flats.map((f) => f.toJson()).toList()),
    );
  }

  Future<List<MaintenancePayment>> loadPayments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_paymentsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => MaintenancePayment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePayments(List<MaintenancePayment> payments) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _paymentsKey,
      jsonEncode(payments.map((p) => p.toJson()).toList()),
    );
  }

  Future<List<ExpenseModel>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_expensesKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ExpenseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveExpenses(List<ExpenseModel> expenses) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _expensesKey,
      jsonEncode(expenses.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<ExigencyFund>> loadExigencyFunds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_exigencyKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ExigencyFund.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveExigencyFunds(List<ExigencyFund> funds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _exigencyKey,
      jsonEncode(funds.map((f) => f.toJson()).toList()),
    );
  }

  Future<List<ImportantContact>> loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_contactsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ImportantContact.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveContacts(List<ImportantContact> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _contactsKey,
      jsonEncode(contacts.map((c) => c.toJson()).toList()),
    );
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
