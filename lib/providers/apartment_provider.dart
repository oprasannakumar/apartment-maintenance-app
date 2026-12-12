import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_settings.dart';
import '../models/exigency_model.dart';
import '../models/expense_model.dart';
import '../models/flat_model.dart';
import '../models/important_contact.dart';
import '../models/maintenance_payment.dart';
import '../services/google_sheets_service.dart';
import '../services/storage_service.dart';
import '../utils/currency_formatter.dart';

class ApartmentProvider extends ChangeNotifier {
  static const MethodChannel _deepLinkChannel = MethodChannel(
    'com.apartment.maintenance.v2/deep_link',
  );

  final StorageService _storage = StorageService();
  final GoogleSheetsService _sheets = GoogleSheetsService();

  AppSettings _settings = const AppSettings();
  List<FlatModel> _flats = [];
  List<MaintenancePayment> _payments = [];
  List<ExpenseModel> _expenses = [];
  List<ExigencyFund> _exigencyFunds = [];
  List<ImportantContact> _contacts = [];
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isLoading = true;
  GoogleSignInAccount? _googleUser;
  bool _isSyncing = false;
  String? _syncError;
  DateTime? _lastSyncTime;
  String? _spreadsheetId;
  Timer? _viewerRefreshTimer;
  bool _isBackgroundRefreshing = false;

  AppSettings get settings => _settings;
  List<FlatModel> get flats => _flats;
  List<MaintenancePayment> get payments => _payments;
  List<ExpenseModel> get expenses => _expenses;
  List<ExigencyFund> get exigencyFunds => _exigencyFunds;
  List<ImportantContact> get contacts => _contacts;
  DateTime get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  GoogleSignInAccount? get googleUser => _googleUser;
  bool get isGoogleConnected => _googleUser != null;
  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;
  DateTime? get lastSyncTime => _lastSyncTime;
  String? get spreadsheetId => _spreadsheetId;
  bool get isViewerMode => _settings.isViewerMode;
  bool get shouldHidePhones => false;

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    _settings = await _storage.loadSettings();
    _flats = await _storage.loadFlats();
    _payments = await _storage.loadPayments();
    _expenses = await _storage.loadExpenses();
    _exigencyFunds = await _storage.loadExigencyFunds();
    _contacts = await _storage.loadContacts();
    if (_settings.isSetupComplete && _flats.isEmpty) {
      _flats = generateDefaultFlats(
        _settings.totalFloors,
        _settings.flatsPerFloor,
      );
      await _storage.saveFlats(_flats);
    }
    _googleUser = await _sheets.initSilentSignIn();
    _lastSyncTime = await _sheets.getLastSyncTime();
    _spreadsheetId = await _sheets.getSavedSpreadsheetId();
    _setupDeepLinkListener();
    final initialLink = await _getInitialDeepLink();
    if (initialLink != null &&
        (!_settings.isSetupComplete || _settings.isViewerMode)) {
      _isLoading = false;
      notifyListeners();
      await joinWithInvite(initialLink);
      return;
    }
    _isLoading = false;
    notifyListeners();
    if (isViewerMode && _spreadsheetId != null) {
      unawaited(restoreFromSheets(silent: true));
      _startViewerAutoRefresh();
    }
  }

  void _setupDeepLinkListener() {
    _deepLinkChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNewLink') {
        final link = call.arguments as String?;
        if (link != null &&
            link.isNotEmpty &&
            (!_settings.isSetupComplete || _settings.isViewerMode)) {
          await joinWithInvite(link);
        }
      }
    });
  }

  Future<String?> _getInitialDeepLink() async {
    try {
      return await _deepLinkChannel.invokeMethod<String>('getInitialLink');
    } catch (_) {
      return null;
    }
  }

  void _startViewerAutoRefresh() {
    _viewerRefreshTimer?.cancel();
    if (!isViewerMode || _spreadsheetId == null) return;
    _viewerRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!isViewerMode ||
          _spreadsheetId == null ||
          _isSyncing ||
          _isBackgroundRefreshing) {
        return;
      }
      unawaited(restoreFromSheets(silent: true));
    });
  }

  void _stopViewerAutoRefresh() {
    _viewerRefreshTimer?.cancel();
    _viewerRefreshTimer = null;
  }

  @override
  void dispose() {
    _stopViewerAutoRefresh();
    super.dispose();
  }

  Future<bool> connectGoogle() async {
    _syncError = null;
    try {
      final account = await _sheets.signIn();
      _googleUser = account;
      notifyListeners();
      return account != null;
    } catch (e) {
      _syncError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnectGoogle() async {
    await _sheets.signOut();
    _googleUser = null;
    _syncError = null;
    notifyListeners();
  }

  Future<bool> syncNowToSheets() async {
    if (_googleUser == null || isViewerMode) return false;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      await _sheets.syncAll(
        settings: _settings,
        flats: _flats,
        payments: _payments,
        expenses: _expenses,
        exigencyFunds: _exigencyFunds,
        contacts: _contacts,
      );
      _lastSyncTime = await _sheets.getLastSyncTime();
      _spreadsheetId = await _sheets.getSavedSpreadsheetId();
      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (e) {
      _syncError = e.toString();
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> restoreFromSheets({bool silent = false}) async {
    final keepViewerMode = _settings.isViewerMode;
    if (!keepViewerMode && _googleUser == null) return false;
    if (keepViewerMode && (_spreadsheetId == null || _spreadsheetId!.isEmpty)) {
      return false;
    }
    if (silent && (_isSyncing || _isBackgroundRefreshing)) return false;
    if (silent) {
      _isBackgroundRefreshing = true;
    } else {
      _isSyncing = true;
      _syncError = null;
      notifyListeners();
    }
    try {
      final data = await _sheets.restoreAll(publicOnly: keepViewerMode);
      if (silent && data.flats.isEmpty) {
        _isBackgroundRefreshing = false;
        return false;
      }
      _settings = data.settings.copyWith(
        isViewerMode: keepViewerMode,
        isSetupComplete: keepViewerMode ? true : data.settings.isSetupComplete,
      );
      _flats = data.flats;
      _payments = data.payments;
      _expenses = data.expenses;
      _exigencyFunds = data.exigencyFunds;
      _contacts = data.contacts;

      await _storage.saveSettings(_settings);
      await _storage.saveFlats(_flats);
      await _storage.savePayments(_payments);
      await _storage.saveExpenses(_expenses);
      await _storage.saveExigencyFunds(_exigencyFunds);
      await _storage.saveContacts(_contacts);

      _lastSyncTime = await _sheets.getLastSyncTime();
      _spreadsheetId = await _sheets.getSavedSpreadsheetId();
      if (silent) {
        _isBackgroundRefreshing = false;
      } else {
        _isSyncing = false;
      }
      notifyListeners();
      return true;
    } catch (e) {
      if (silent) {
        _isBackgroundRefreshing = false;
      } else {
        _syncError = e.toString();
        _isSyncing = false;
        notifyListeners();
      }
      return false;
    }
  }

  Future<String?> createViewerInviteLink() async {
    if (_googleUser == null || isViewerMode) return null;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      await _sheets.syncAll(
        settings: _settings,
        flats: _flats,
        payments: _payments,
        expenses: _expenses,
        exigencyFunds: _exigencyFunds,
        contacts: _contacts,
      );
      final link = await _sheets.createViewerInviteLink();
      _lastSyncTime = await _sheets.getLastSyncTime();
      _spreadsheetId = await _sheets.getSavedSpreadsheetId();
      _isSyncing = false;
      notifyListeners();
      return link;
    } catch (e) {
      _syncError = e.toString();
      _isSyncing = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> joinWithInvite(String inviteInput) async {
    final sheetId = _sheets.extractSpreadsheetId(inviteInput);
    if (sheetId == null) {
      _syncError = 'Invalid invite link or Spreadsheet ID.';
      notifyListeners();
      return false;
    }
    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      await _sheets.setSavedSpreadsheetId(sheetId);
      final data = await _sheets.restoreAll(publicOnly: true);
      if (data.flats.isEmpty) {
        throw Exception(
          'Could not read society data. Make sure the admin enabled viewer sharing.',
        );
      }
      _settings = data.settings.copyWith(
        isSetupComplete: true,
        isViewerMode: true,
      );
      _flats = data.flats;
      _payments = data.payments;
      _expenses = data.expenses;
      _exigencyFunds = data.exigencyFunds;
      _contacts = data.contacts;

      await _storage.saveSettings(_settings);
      await _storage.saveFlats(_flats);
      await _storage.savePayments(_payments);
      await _storage.saveExpenses(_expenses);
      await _storage.saveExigencyFunds(_exigencyFunds);
      await _storage.saveContacts(_contacts);

      _lastSyncTime = await _sheets.getLastSyncTime();
      _spreadsheetId = sheetId;
      _isSyncing = false;
      notifyListeners();
      _startViewerAutoRefresh();
      return true;
    } catch (e) {
      _syncError = e.toString();
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  void _autoSync(Future<void> Function() task) {
    if (_googleUser == null || isViewerMode) return;
    Future(() async {
      try {
        await task();
        _lastSyncTime = await _sheets.getLastSyncTime();
        _spreadsheetId = await _sheets.getSavedSpreadsheetId();
        _syncError = null;
        notifyListeners();
      } catch (e) {
        _syncError = e.toString();
        notifyListeners();
      }
    });
  }

  List<FlatModel> generateDefaultFlats(int totalFloors, int flatsPerFloor) {
    final generated = <FlatModel>[];
    for (int floor = 1; floor <= totalFloors; floor++) {
      for (int unit = 1; unit <= flatsPerFloor; unit++) {
        final flatNum = '$floor${unit.toString().padLeft(2, '0')}';
        generated.add(
          FlatModel(
            id: flatNum,
            flatNumber: flatNum,
            floor: floor,
            isOccupied: true,
          ),
        );
      }
    }
    return generated;
  }

  Future<void> createSettings({
    required String apartmentName,
    required int totalFloors,
    required int flatsPerFloor,
    required double occupiedRate,
    required double vacantRate,
    required double openingBalance,
  }) async {
    _settings = AppSettings(
      apartmentName: apartmentName,
      totalFloors: totalFloors,
      flatsPerFloor: flatsPerFloor,
      occupiedRate: occupiedRate,
      vacantRate: vacantRate,
      openingBalance: openingBalance,
      isSetupComplete: true,
    );
    _flats = generateDefaultFlats(totalFloors, flatsPerFloor);
    await _storage.saveSettings(_settings);
    await _storage.saveFlats(_flats);
    notifyListeners();
    _autoSync(() => _sheets.syncSettingsAndFlats(_settings, _flats));
  }

  Future<void> saveSettings(AppSettings updated) async {
    _settings = updated;
    await _storage.saveSettings(_settings);
    notifyListeners();
    _autoSync(() => _sheets.syncSettingsAndFlats(_settings, _flats));
  }

  Future<void> updateOpeningBalance(double newBalance) async {
    _settings = _settings.copyWith(openingBalance: newBalance);
    await _storage.saveSettings(_settings);
    notifyListeners();
    _autoSync(() => _sheets.syncSettingsAndFlats(_settings, _flats));
  }

  bool get isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonth.year == now.year &&
        _selectedMonth.month == now.month;
  }

  void setSelectedMonth(DateTime month) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final target = DateTime(month.year, month.month);
    _selectedMonth = target.isAfter(currentMonth) ? currentMonth : target;
    notifyListeners();
  }

  List<FlatModel> getFlatsForFloor(int floor) {
    return _flats.where((f) => f.floor == floor).toList()
      ..sort((a, b) => a.flatNumber.compareTo(b.flatNumber));
  }

  FlatModel? getFlatById(String id) {
    try {
      return _flats.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateFlat(FlatModel updated) async {
    final idx = _flats.indexWhere((f) => f.id == updated.id);
    if (idx != -1) {
      _flats[idx] = updated;
      await _storage.saveFlats(_flats);
      notifyListeners();
      _autoSync(() => _sheets.syncSettingsAndFlats(_settings, _flats));
    }
  }

  Future<void> updateFlatMonthOccupancy(
    FlatModel flat, {
    bool? isOccupied,
    String? occupiedBy,
    DateTime? month,
  }) async {
    final key = CurrencyFormatter.monthKey(month ?? _selectedMonth);
    final current = getFlatById(flat.id) ?? flat;
    await updateFlat(
      current.withMonthOccupancy(
        key,
        isOccupied: isOccupied,
        occupiedBy: occupiedBy,
      ),
    );
  }

  double expectedFeeForFlat(FlatModel flat, [DateTime? month]) {
    final target = month ?? _selectedMonth;
    final prevMonth = DateTime(target.year, target.month - 1);
    final prevKey = CurrencyFormatter.monthKey(prevMonth);
    return flat.isOccupiedForMonth(prevKey)
        ? _settings.occupiedRate
        : _settings.vacantRate;
  }

  MaintenancePayment? getPaymentForFlat(String flatId, [DateTime? month]) {
    final key = CurrencyFormatter.monthKey(month ?? _selectedMonth);
    try {
      return _payments.firstWhere(
        (p) => p.flatId == flatId && p.monthKey == key,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> recordMaintenancePayment({
    required FlatModel flat,
    required double amount,
    required bool isPaid,
    String paidVia = 'UPI',
    String notes = '',
    DateTime? paidDate,
  }) async {
    final key = CurrencyFormatter.monthKey(_selectedMonth);
    final idx = _payments.indexWhere(
      (p) => p.flatId == flat.id && p.monthKey == key,
    );
    final payment = MaintenancePayment(
      id: '${flat.id}_$key',
      flatId: flat.id,
      flatNumber: flat.flatNumber,
      monthKey: key,
      amountPaid: isPaid ? amount : 0,
      isPaid: isPaid,
      paidDate: isPaid ? (paidDate ?? DateTime.now()) : null,
      paidVia: paidVia,
      notes: notes,
    );
    if (idx != -1) {
      _payments[idx] = payment;
    } else {
      _payments.add(payment);
    }
    await _storage.savePayments(_payments);
    notifyListeners();
    _autoSync(() => _sheets.syncMaintenance(_payments));
  }

  Future<void> markAllMonthAsPaid({String paidVia = 'UPI'}) async {
    final key = CurrencyFormatter.monthKey(_selectedMonth);
    for (final flat in _flats) {
      final existing = getPaymentForFlat(flat.id);
      if (existing == null || !existing.isPaid) {
        final payment = MaintenancePayment(
          id: '${flat.id}_$key',
          flatId: flat.id,
          flatNumber: flat.flatNumber,
          monthKey: key,
          amountPaid: expectedFeeForFlat(flat),
          isPaid: true,
          paidDate: DateTime.now(),
          paidVia: paidVia,
        );
        final idx = _payments.indexWhere(
          (p) => p.flatId == flat.id && p.monthKey == key,
        );
        if (idx != -1) {
          _payments[idx] = payment;
        } else {
          _payments.add(payment);
        }
      }
    }
    await _storage.savePayments(_payments);
    notifyListeners();
    _autoSync(() => _sheets.syncMaintenance(_payments));
  }

  double get monthlyCollectedMaintenance {
    final key = CurrencyFormatter.monthKey(_selectedMonth);
    return _payments
        .where((p) => p.monthKey == key && p.isPaid)
        .fold(0.0, (sum, p) => sum + p.amountPaid);
  }

  double get monthlyExpectedMaintenance {
    return _flats.fold(0.0, (sum, f) => sum + expectedFeeForFlat(f));
  }

  double get monthlyPendingMaintenance {
    final pending = monthlyExpectedMaintenance - monthlyCollectedMaintenance;
    return pending < 0 ? 0 : pending;
  }

  int get monthlyPaidCount {
    final key = CurrencyFormatter.monthKey(_selectedMonth);
    return _payments.where((p) => p.monthKey == key && p.isPaid).length;
  }

  double get totalMaintenanceCollectedAllTime {
    return _payments
        .where((p) => p.isPaid)
        .fold(0.0, (sum, p) => sum + p.amountPaid);
  }

  Future<void> addExpense(ExpenseModel expense) async {
    _expenses.insert(0, expense);
    await _storage.saveExpenses(_expenses);
    notifyListeners();
    _autoSync(() => _sheets.syncExpenses(_expenses));
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    final idx = _expenses.indexWhere((e) => e.id == expense.id);
    if (idx != -1) {
      _expenses[idx] = expense;
      await _storage.saveExpenses(_expenses);
      notifyListeners();
      _autoSync(() => _sheets.syncExpenses(_expenses));
    }
  }

  Future<void> deleteExpense(String id) async {
    _expenses.removeWhere((e) => e.id == id);
    await _storage.saveExpenses(_expenses);
    notifyListeners();
    _autoSync(() => _sheets.syncExpenses(_expenses));
  }

  List<ExpenseModel> getExpensesForSelectedMonth() {
    return _expenses
        .where(
          (e) =>
              e.date.year == _selectedMonth.year &&
              e.date.month == _selectedMonth.month,
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  double get monthlyExpensesTotal {
    return getExpensesForSelectedMonth().fold(
      0.0,
      (sum, e) => sum + e.amount,
    );
  }

  double get totalExpensesAllTime {
    return _expenses.fold(0.0, (sum, e) => sum + e.amount);
  }

  Future<void> createExigencyFund({
    required String title,
    required String description,
    required double amountPerFlat,
  }) async {
    final payments = _flats
        .map(
          (f) => ExigencyFlatPayment(
            flatId: f.id,
            flatNumber: f.flatNumber,
            isPaid: false,
            amountPaid: 0,
          ),
        )
        .toList();
    final fund = ExigencyFund(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      description: description,
      amountPerFlat: amountPerFlat,
      createdAt: DateTime.now(),
      payments: payments,
    );
    _exigencyFunds.insert(0, fund);
    await _storage.saveExigencyFunds(_exigencyFunds);
    notifyListeners();
    _autoSync(() => _sheets.syncExigencyFund(fund, _exigencyFunds));
  }

  Future<void> toggleExigencyPayment(
    String fundId,
    String flatId, {
    String paidVia = 'UPI',
  }) async {
    final fundIdx = _exigencyFunds.indexWhere((f) => f.id == fundId);
    if (fundIdx == -1) return;
    final fund = _exigencyFunds[fundIdx];
    final updatedPayments = fund.payments.map((p) {
      if (p.flatId != flatId) return p;
      final nextPaid = !p.isPaid;
      return p.copyWith(
        isPaid: nextPaid,
        amountPaid: nextPaid ? fund.amountPerFlat : 0,
        paidDate: nextPaid ? DateTime.now() : null,
        paidVia: paidVia,
      );
    }).toList();
    final updatedFund = fund.copyWith(payments: updatedPayments);
    _exigencyFunds[fundIdx] = updatedFund;
    await _storage.saveExigencyFunds(_exigencyFunds);
    notifyListeners();
    _autoSync(() => _sheets.syncExigencyFund(updatedFund, _exigencyFunds));
  }

  Future<void> addContact(ImportantContact contact) async {
    _contacts.add(contact);
    await _storage.saveContacts(_contacts);
    notifyListeners();
    _autoSync(() => _sheets.syncContacts(_contacts));
  }

  Future<void> updateContact(ImportantContact updated) async {
    final idx = _contacts.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      _contacts[idx] = updated;
      await _storage.saveContacts(_contacts);
      notifyListeners();
      _autoSync(() => _sheets.syncContacts(_contacts));
    }
  }

  Future<void> deleteContact(String id) async {
    _contacts.removeWhere((c) => c.id == id);
    await _storage.saveContacts(_contacts);
    notifyListeners();
    _autoSync(() => _sheets.syncContacts(_contacts));
  }

  Future<void> deleteExigencyFund(String fundId) async {
    _exigencyFunds.removeWhere((f) => f.id == fundId);
    await _storage.saveExigencyFunds(_exigencyFunds);
    notifyListeners();
    _autoSync(() => _sheets.syncAll(
          settings: _settings,
          flats: _flats,
          payments: _payments,
          expenses: _expenses,
          exigencyFunds: _exigencyFunds,
          contacts: _contacts,
        ));
  }

  double getExigencySpent(String fundId) {
    return _expenses
        .where((e) => e.exigencyFundId == fundId)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double get totalExigencyCollectedAllTime {
    return _exigencyFunds.fold(0.0, (sum, f) => sum + f.collectedAmount);
  }

  double get currentBalance {
    return _settings.openingBalance +
        totalMaintenanceCollectedAllTime +
        totalExigencyCollectedAllTime -
        totalExpensesAllTime;
  }

  String buildMaintenanceReport([DateTime? month]) {
    final targetMonth = month ?? _selectedMonth;
    final monthLabel = CurrencyFormatter.formatMonthYear(targetMonth);
    final key = CurrencyFormatter.monthKey(targetMonth);

    final paidFlats = <String>[];
    final pendingFlats = <String>[];
    double collected = 0;

    for (final flat in _flats) {
      MaintenancePayment? payment;
      try {
        payment = _payments.firstWhere(
          (p) => p.flatId == flat.id && p.monthKey == key && p.isPaid,
        );
      } catch (_) {
        payment = null;
      }
      if (payment != null) {
        collected += payment.amountPaid;
        paidFlats.add(
          '${flat.flatNumber} (${CurrencyFormatter.format(payment.amountPaid)})',
        );
      } else {
        pendingFlats.add(
          '${flat.flatNumber} (${CurrencyFormatter.format(expectedFeeForFlat(flat))})',
        );
      }
    }

    final buffer = StringBuffer()
      ..writeln('*${_settings.apartmentName} - Maintenance Report*')
      ..writeln('Month: $monthLabel')
      ..writeln('----------------------------------------')
      ..writeln(
        'Collected: ${CurrencyFormatter.format(collected)} (${paidFlats.length}/${_flats.length} Flats)',
      )
      ..writeln(
        'Pending: ${CurrencyFormatter.format((monthlyExpectedMaintenance - collected).clamp(0, double.infinity))} (${pendingFlats.length} Flats)',
      )
      ..writeln(
        'Current Balance: ${CurrencyFormatter.format(currentBalance)}',
      )
      ..writeln('----------------------------------------')
      ..writeln(
        '*Paid Flats (${paidFlats.length}):* ${paidFlats.isEmpty ? 'None' : paidFlats.join(', ')}',
      )
      ..writeln('')
      ..writeln(
        '*Pending Flats (${pendingFlats.length}):* ${pendingFlats.isEmpty ? 'None 🎉' : pendingFlats.join(', ')}',
      );

    return buffer.toString().trim();
  }

  String buildExigencyReport(ExigencyFund fund) {
    final paidFlats = <String>[];
    final pendingFlats = <String>[];

    for (final p in fund.payments) {
      if (p.isPaid) {
        paidFlats.add(p.flatNumber);
      } else {
        pendingFlats.add(p.flatNumber);
      }
    }

    final pct = fund.totalFlats == 0
        ? 0
        : ((fund.paidCount / fund.totalFlats) * 100).round();

    final spent = getExigencySpent(fund.id);
    final remaining = fund.collectedAmount - spent;

    final buffer = StringBuffer()
      ..writeln('*${_settings.apartmentName} - Exigency Fund Report*')
      ..writeln('Fund: ${fund.title}')
      ..ifNotEmpty(fund.description, (b, d) => b.writeln('Note: $d'))
      ..writeln(
        'Created: ${CurrencyFormatter.formatDate(fund.createdAt)}',
      )
      ..writeln('----------------------------------------')
      ..writeln(
        'Rate Per Flat: ${CurrencyFormatter.format(fund.amountPerFlat)}',
      )
      ..writeln(
        'Collected: ${CurrencyFormatter.format(fund.collectedAmount)} (${fund.paidCount}/${fund.totalFlats} Flats - $pct%)',
      )
      ..ifTrue(
        spent > 0,
        (b) => b
          ..writeln('Spent: ${CurrencyFormatter.format(spent)}')
          ..writeln('Remaining: ${CurrencyFormatter.format(remaining)}'),
      )
      ..writeln(
        'Pending: ${CurrencyFormatter.format(fund.pendingAmount)} (${pendingFlats.length} Flats)',
      )
      ..writeln(
        'Total Target: ${CurrencyFormatter.format(fund.totalTarget)}',
      )
      ..writeln('----------------------------------------')
      ..writeln(
        '*Paid Flats (${paidFlats.length}):* ${paidFlats.isEmpty ? 'None' : paidFlats.join(', ')}',
      )
      ..writeln('')
      ..writeln(
        '*Pending Flats (${pendingFlats.length}):* ${pendingFlats.isEmpty ? 'None 🎉' : pendingFlats.join(', ')}',
      );

    return buffer.toString().trim();
  }

  Future<void> resetAllData() async {
    _stopViewerAutoRefresh();
    await _storage.clearAll();
    _settings = const AppSettings();
    _flats = [];
    _payments = [];
    _expenses = [];
    _exigencyFunds = [];
    _contacts = [];
    notifyListeners();
  }
}

extension _StringBufferExt on StringBuffer {
  StringBuffer ifNotEmpty(
    String value,
    void Function(StringBuffer, String) fn,
  ) {
    if (value.trim().isNotEmpty) {
      fn(this, value.trim());
    }
    return this;
  }

  StringBuffer ifTrue(
    bool condition,
    void Function(StringBuffer) fn,
  ) {
    if (condition) {
      fn(this);
    }
    return this;
  }
}
