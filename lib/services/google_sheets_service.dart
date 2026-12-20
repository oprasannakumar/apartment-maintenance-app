import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/exigency_model.dart';
import '../models/expense_model.dart';
import '../models/flat_model.dart';
import '../models/important_contact.dart';
import '../models/maintenance_payment.dart';

class RestoredBackupData {
  final AppSettings settings;
  final List<FlatModel> flats;
  final List<MaintenancePayment> payments;
  final List<ExpenseModel> expenses;
  final List<ExigencyFund> exigencyFunds;
  final List<ImportantContact> contacts;

  const RestoredBackupData({
    required this.settings,
    required this.flats,
    required this.payments,
    required this.expenses,
    required this.exigencyFunds,
    required this.contacts,
  });
}

class GoogleSheetsService {
  static const String _spreadsheetTitle = 'Apartment Maintenance Backup';
  static const String _spreadsheetIdKey = 'google_spreadsheet_id';
  static const String _lastSyncKey = 'google_last_sync';

  static final DateFormat _dateFmt = DateFormat('yyyy-MM-dd');

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const [
      'https://www.googleapis.com/auth/spreadsheets',
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  Future<GoogleSignInAccount?> initSilentSignIn() async {
    try {
      return await _googleSignIn.signInSilently();
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    return await _googleSignIn.signIn();
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }

  Future<String?> getSavedSpreadsheetId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_spreadsheetIdKey);
  }

  Future<void> setSavedSpreadsheetId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id.trim().isEmpty) {
      await prefs.remove(_spreadsheetIdKey);
    } else {
      await prefs.setString(_spreadsheetIdKey, id.trim());
    }
  }

  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncKey);
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  Future<void> _saveLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  /// Extracts a Google Spreadsheet ID from an invite link, Sheets URL, or raw ID.
  String? extractSpreadsheetId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('sheet')) {
      final id = uri.queryParameters['sheet']?.trim();
      if (id != null && id.isNotEmpty) return id;
    }
    final urlMatch =
        RegExp(r'/spreadsheets/d/([a-zA-Z0-9-_]+)').firstMatch(trimmed);
    if (urlMatch != null) return urlMatch.group(1);
    final rawMatch = RegExp(r'^[a-zA-Z0-9-_]{20,}$').firstMatch(trimmed);
    if (rawMatch != null) return trimmed;
    return null;
  }

  /// Enables "Anyone with the link can view" on the spreadsheet and returns the invite link.
  Future<String> createViewerInviteLink() async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);
    final resp = await http.post(
      Uri.parse(
        'https://www.googleapis.com/drive/v3/files/$spreadsheetId/permissions',
      ),
      headers: headers,
      body: jsonEncode({
        'role': 'reader',
        'type': 'anyone',
      }),
    );
    if (resp.statusCode != 200 && resp.statusCode != 201) {
      throw Exception('Failed to enable viewer sharing: ${resp.body}');
    }
    return 'aptmaint://join?sheet=$spreadsheetId';
  }

  Future<Map<String, String>> _authHeaders() async {
    var user = _googleSignIn.currentUser;
    user ??= await _googleSignIn.signInSilently();
    if (user == null) {
      throw Exception('Google account not connected.');
    }
    final headers = await user.authHeaders;
    return {
      ...headers,
      'Content-Type': 'application/json',
    };
  }

  String sanitizeSheetName(String raw) {
    // Google Sheets tab names cannot contain : \ / ? * [ ] and max 100 chars.
    final cleaned = raw.replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ').trim();
    if (cleaned.isEmpty) return 'Exigency Fund';
    return cleaned.length > 90 ? cleaned.substring(0, 90) : cleaned;
  }

  Future<String> _findOrCreateSpreadsheet(Map<String, String> headers) async {
    final savedId = await getSavedSpreadsheetId();
    if (savedId != null && savedId.isNotEmpty) {
      final check = await http.get(
        Uri.parse(
          'https://sheets.googleapis.com/v4/spreadsheets/$savedId?fields=spreadsheetId',
        ),
        headers: headers,
      );
      if (check.statusCode == 200) {
        return savedId;
      }
    }

    // Search Drive for existing backup spreadsheet (crucial after app wipe)
    final q = Uri.encodeQueryComponent(
      "name='$_spreadsheetTitle' and mimeType='application/vnd.google-apps.spreadsheet' and trashed=false",
    );
    final driveResp = await http.get(
      Uri.parse(
        'https://www.googleapis.com/drive/v3/files?q=$q&fields=files(id,name)',
      ),
      headers: headers,
    );
    if (driveResp.statusCode == 200) {
      final data = jsonDecode(driveResp.body) as Map<String, dynamic>;
      final files = data['files'] as List<dynamic>? ?? [];
      if (files.isNotEmpty) {
        final foundId = (files.first as Map<String, dynamic>)['id'] as String;
        await setSavedSpreadsheetId(foundId);
        return foundId;
      }
    }

    // Create new spreadsheet
    final createResp = await http.post(
      Uri.parse('https://sheets.googleapis.com/v4/spreadsheets'),
      headers: headers,
      body: jsonEncode({
        'properties': {'title': _spreadsheetTitle},
        'sheets': [
          {'properties': {'title': 'Maintenance'}},
          {'properties': {'title': 'Expenses'}},
          {'properties': {'title': 'Settings'}},
          {'properties': {'title': 'Flats'}},
          {'properties': {'title': 'Exigency_Index'}},
        ],
      }),
    );
    if (createResp.statusCode != 200) {
      throw Exception('Failed to create spreadsheet: ${createResp.body}');
    }
    final created = jsonDecode(createResp.body) as Map<String, dynamic>;
    final newId = created['spreadsheetId'] as String;
    await setSavedSpreadsheetId(newId);
    return newId;
  }

  Future<Set<String>> _getSheetTitles(
    String spreadsheetId,
    Map<String, String> headers,
  ) async {
    final resp = await http.get(
      Uri.parse(
        'https://sheets.googleapis.com/v4/spreadsheets/$spreadsheetId?fields=sheets.properties.title',
      ),
      headers: headers,
    );
    if (resp.statusCode != 200) {
      throw Exception('Failed to read spreadsheet metadata: ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final sheets = data['sheets'] as List<dynamic>? ?? [];
    return sheets
        .map(
          (s) =>
              ((s as Map<String, dynamic>)['properties']
                  as Map<String, dynamic>)['title'] as String,
        )
        .toSet();
  }

  Future<void> _ensureSheetExists(
    String spreadsheetId,
    String title,
    Map<String, String> headers,
  ) async {
    final existing = await _getSheetTitles(spreadsheetId, headers);
    if (existing.contains(title)) return;
    final resp = await http.post(
      Uri.parse(
        'https://sheets.googleapis.com/v4/spreadsheets/$spreadsheetId:batchUpdate',
      ),
      headers: headers,
      body: jsonEncode({
        'requests': [
          {
            'addSheet': {
              'properties': {'title': title},
            },
          },
        ],
      }),
    );
    if (resp.statusCode != 200) {
      throw Exception('Failed to add sheet "$title": ${resp.body}');
    }
  }

  Future<void> _clearAndWriteSheet(
    String spreadsheetId,
    String title,
    List<List<dynamic>> rows,
    Map<String, String> headers,
  ) async {
    await _ensureSheetExists(spreadsheetId, title, headers);
    final encodedRange = Uri.encodeComponent("'$title'!A1:Z5000");
    await http.post(
      Uri.parse(
        'https://sheets.googleapis.com/v4/spreadsheets/$spreadsheetId/values/$encodedRange:clear',
      ),
      headers: headers,
    );

    final writeRange = Uri.encodeComponent("'$title'!A1");
    final resp = await http.put(
      Uri.parse(
        'https://sheets.googleapis.com/v4/spreadsheets/$spreadsheetId/values/$writeRange?valueInputOption=RAW',
      ),
      headers: headers,
      body: jsonEncode({'values': rows}),
    );
    if (resp.statusCode != 200) {
      throw Exception('Failed to write sheet "$title": ${resp.body}');
    }
  }

  Future<List<List<dynamic>>> _readSheet(
    String spreadsheetId,
    String title,
    Map<String, String> headers,
  ) async {
    final encodedRange = Uri.encodeComponent("'$title'!A1:Z5000");
    final resp = await http.get(
      Uri.parse(
        'https://sheets.googleapis.com/v4/spreadsheets/$spreadsheetId/values/$encodedRange',
      ),
      headers: headers,
    );
    if (resp.statusCode != 200) return [];
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final values = data['values'] as List<dynamic>? ?? [];
    return values.map((r) => List<dynamic>.from(r as List<dynamic>)).toList();
  }

  Future<List<List<dynamic>>> _readPublicSheet(
    String spreadsheetId,
    String title,
  ) async {
    final encodedSheet = Uri.encodeComponent(title);
    final resp = await http.get(
      Uri.parse(
        'https://docs.google.com/spreadsheets/d/$spreadsheetId/gviz/tq?tqx=out:json&sheet=$encodedSheet',
      ),
    );
    if (resp.statusCode != 200) return [];
    final text = resp.body;
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) return [];
    final data = jsonDecode(text.substring(start, end + 1)) as Map<String, dynamic>;
    if (data['status'] == 'error') return [];
    final table = data['table'] as Map<String, dynamic>? ?? {};
    final cols = (table['cols'] as List<dynamic>? ?? [])
        .map((c) => ((c as Map<String, dynamic>)['label'] ?? '').toString())
        .toList();
    final rawRows = table['rows'] as List<dynamic>? ?? [];
    final rows = rawRows.map((r) {
      final cells = (r as Map<String, dynamic>)['c'] as List<dynamic>? ?? [];
      return cells.map<dynamic>((cell) {
        if (cell == null) return '';
        final m = cell as Map<String, dynamic>;
        final v = m['v'];
        if (v == null) return '';
        final f = m['f'];
        if (f != null && v.toString().startsWith('Date(')) {
          return f.toString();
        }
        if (v is num && v == v.toInt()) {
          return v.toInt().toString();
        }
        return v;
      }).toList();
    }).toList();
    if (cols.any((c) => c.trim().isNotEmpty)) {
      return [cols, ...rows];
    }
    return rows;
  }

  Future<void> syncAll({
    required AppSettings settings,
    required List<FlatModel> flats,
    required List<MaintenancePayment> payments,
    required List<ExpenseModel> expenses,
    required List<ExigencyFund> exigencyFunds,
    required List<ImportantContact> contacts,
  }) async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);

    await _writeSettingsAndFlats(spreadsheetId, settings, flats, headers);
    await _writeMaintenance(spreadsheetId, payments, headers);
    await _writeExpenses(spreadsheetId, expenses, headers);
    await _writeExigencyAll(spreadsheetId, exigencyFunds, headers);
    await _writeContacts(spreadsheetId, contacts, headers);
    await _saveLastSyncTime();
  }

  Future<void> syncContacts(List<ImportantContact> contacts) async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);
    await _writeContacts(spreadsheetId, contacts, headers);
    await _saveLastSyncTime();
  }

  Future<void> syncSettingsAndFlats(
    AppSettings settings,
    List<FlatModel> flats,
  ) async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);
    await _writeSettingsAndFlats(spreadsheetId, settings, flats, headers);
    await _saveLastSyncTime();
  }

  Future<void> syncMaintenance(List<MaintenancePayment> payments) async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);
    await _writeMaintenance(spreadsheetId, payments, headers);
    await _saveLastSyncTime();
  }

  Future<void> syncExpenses(List<ExpenseModel> expenses) async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);
    await _writeExpenses(spreadsheetId, expenses, headers);
    await _saveLastSyncTime();
  }

  Future<void> syncExigencyFund(
    ExigencyFund fund,
    List<ExigencyFund> allFunds,
  ) async {
    final headers = await _authHeaders();
    final spreadsheetId = await _findOrCreateSpreadsheet(headers);
    await _writeExigencyIndex(spreadsheetId, allFunds, headers);
    await _writeSingleExigencySheet(spreadsheetId, fund, headers);
    await _saveLastSyncTime();
  }

  Future<void> _writeSettingsAndFlats(
    String spreadsheetId,
    AppSettings settings,
    List<FlatModel> flats,
    Map<String, String> headers,
  ) async {
    final settingsRows = <List<dynamic>>[
      ['Key', 'Value'],
      ['apartmentName', settings.apartmentName],
      ['totalFloors', settings.totalFloors],
      ['flatsPerFloor', settings.flatsPerFloor],
      ['occupiedRate', settings.occupiedRate],
      ['vacantRate', settings.vacantRate],
      ['openingBalance', settings.openingBalance],
      ['isSetupComplete', settings.isSetupComplete],
      ['hidePhonesForViewers', settings.hidePhonesForViewers],
      ['blocks', jsonEncode(settings.blocks)],
      ['namingStyle', settings.namingStyle],
      ['groundFloorMode', settings.groundFloorMode],
      ['floorLabels', jsonEncode(settings.floorLabels)],
    ];
    await _clearAndWriteSheet(spreadsheetId, 'Settings', settingsRows, headers);

    final sortedFlats = [...flats]
      ..sort((a, b) {
        final blkCmp = a.block.compareTo(b.block);
        if (blkCmp != 0) return blkCmp;
        final flrCmp = a.floor.compareTo(b.floor);
        if (flrCmp != 0) return flrCmp;
        return a.flatNumber.compareTo(b.flatNumber);
      });
    final flatRows = <List<dynamic>>[
      [
        'Flat Number',
        'Floor',
        'Occupied',
        'Occupied By',
        'Owner Name',
        'Owner Phone',
        'Resident Name',
        'Resident Phone',
        'Monthly Occupancy',
        'Monthly Occupied By',
        'Block',
        'Floor Label',
      ],
      ...sortedFlats.map((f) => [
            f.flatNumber,
            f.floor,
            f.isOccupied ? 'YES' : 'NO',
            f.occupiedBy.toUpperCase(),
            f.ownerName,
            f.ownerPhone,
            f.residentName,
            f.phone,
            jsonEncode(f.monthlyOccupancy),
            jsonEncode(f.monthlyOccupiedBy),
            f.block,
            f.floorLabel,
          ]),
    ];
    await _clearAndWriteSheet(spreadsheetId, 'Flats', flatRows, headers);
  }

  Future<void> _writeMaintenance(
    String spreadsheetId,
    List<MaintenancePayment> payments,
    Map<String, String> headers,
  ) async {
    final sorted = [...payments]..sort((a, b) {
        final cmp = a.monthKey.compareTo(b.monthKey);
        return cmp != 0 ? cmp : a.flatNumber.compareTo(b.flatNumber);
      });
    final rows = <List<dynamic>>[
      ['Month', 'Flat', 'Status', 'Amount', 'Payment Date', 'Paid Via', 'Notes'],
      ...sorted.map((p) => [
            p.monthKey,
            p.flatId.isNotEmpty ? p.flatId : p.flatNumber,
            p.isPaid ? 'PAID' : 'PENDING',
            p.amountPaid,
            p.paidDate != null ? _dateFmt.format(p.paidDate!) : '',
            p.paidVia,
            p.notes,
          ]),
    ];
    await _clearAndWriteSheet(spreadsheetId, 'Maintenance', rows, headers);
  }

  Future<void> _writeExpenses(
    String spreadsheetId,
    List<ExpenseModel> expenses,
    Map<String, String> headers,
  ) async {
    final sorted = [...expenses]..sort((a, b) => b.date.compareTo(a.date));
    final rows = <List<dynamic>>[
      [
        'ID',
        'Date',
        'Title',
        'Category',
        'Amount',
        'Paid To',
        'Paid Via',
        'Notes',
        'Exigency Fund ID',
      ],
      ...sorted.map((e) => [
            e.id,
            _dateFmt.format(e.date),
            e.title,
            e.category.name,
            e.amount,
            e.paidTo,
            e.paidVia,
            e.notes,
            e.exigencyFundId ?? '',
          ]),
    ];
    await _clearAndWriteSheet(spreadsheetId, 'Expenses', rows, headers);
  }

  Future<void> _writeExigencyAll(
    String spreadsheetId,
    List<ExigencyFund> funds,
    Map<String, String> headers,
  ) async {
    await _writeExigencyIndex(spreadsheetId, funds, headers);
    for (final fund in funds) {
      await _writeSingleExigencySheet(spreadsheetId, fund, headers);
    }
  }

  Future<void> _writeExigencyIndex(
    String spreadsheetId,
    List<ExigencyFund> funds,
    Map<String, String> headers,
  ) async {
    final rows = <List<dynamic>>[
      ['ID', 'Title', 'Sheet Name', 'Description', 'Amount Per Flat', 'Created At'],
      ...funds.map((f) => [
            f.id,
            f.title,
            sanitizeSheetName(f.title),
            f.description,
            f.amountPerFlat,
            f.createdAt.toIso8601String(),
          ]),
    ];
    await _clearAndWriteSheet(spreadsheetId, 'Exigency_Index', rows, headers);
  }

  Future<void> _writeSingleExigencySheet(
    String spreadsheetId,
    ExigencyFund fund,
    Map<String, String> headers,
  ) async {
    final sheetName = sanitizeSheetName(fund.title);
    final rows = <List<dynamic>>[
      ['Flat Number', 'Status', 'Amount Paid', 'Payment Date', 'Paid Via'],
      ...fund.payments.map((p) => [
            p.flatNumber,
            p.isPaid ? 'PAID' : 'PENDING',
            p.amountPaid,
            p.paidDate != null ? _dateFmt.format(p.paidDate!) : '',
            p.paidVia,
          ]),
    ];
    await _clearAndWriteSheet(spreadsheetId, sheetName, rows, headers);
  }

  Future<void> _writeContacts(
    String spreadsheetId,
    List<ImportantContact> contacts,
    Map<String, String> headers,
  ) async {
    final rows = <List<dynamic>>[
      ['ID', 'Name', 'Category', 'Phone', 'Notes'],
      ...contacts.map((c) => [c.id, c.name, c.category, c.phone, c.notes]),
    ];
    await _clearAndWriteSheet(
      spreadsheetId,
      'Important_Contacts',
      rows,
      headers,
    );
  }

  Future<RestoredBackupData> restoreAll({bool publicOnly = false}) async {
    late final Map<String, String> headers;
    late final String spreadsheetId;
    if (publicOnly) {
      final saved = await getSavedSpreadsheetId();
      if (saved == null || saved.isEmpty) {
        throw Exception('No Sheet ID configured.');
      }
      spreadsheetId = saved;
      headers = const {};
    } else {
      headers = await _authHeaders();
      spreadsheetId = await _findOrCreateSpreadsheet(headers);
    }

    Future<List<List<dynamic>>> readTab(String title) => publicOnly
        ? _readPublicSheet(spreadsheetId, title)
        : _readSheet(spreadsheetId, title, headers);

    // 1. Settings
    final settingsRows = await readTab('Settings');
    final settingsMap = <String, String>{};
    for (int i = 1; i < settingsRows.length; i++) {
      final row = settingsRows[i];
      if (row.length >= 2) {
        settingsMap[row[0].toString()] = row[1].toString();
      }
    }
    List<String> parsedStringList(String? raw) {
      if (raw == null || raw.trim().isEmpty) return const [];
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded.map((e) => e.toString()).toList();
      } catch (_) {
        return raw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }

    final settings = AppSettings(
      apartmentName: settingsMap['apartmentName'] ?? 'My Apartment',
      totalFloors: int.tryParse(settingsMap['totalFloors'] ?? '') ?? 5,
      flatsPerFloor: int.tryParse(settingsMap['flatsPerFloor'] ?? '') ?? 4,
      occupiedRate:
          double.tryParse(settingsMap['occupiedRate'] ?? '') ?? 1500,
      vacantRate: double.tryParse(settingsMap['vacantRate'] ?? '') ?? 1000,
      openingBalance:
          double.tryParse(settingsMap['openingBalance'] ?? '') ?? 0,
      isSetupComplete:
          (settingsMap['isSetupComplete'] ?? 'true').toLowerCase() == 'true',
      hidePhonesForViewers:
          (settingsMap['hidePhonesForViewers'] ?? 'false').toLowerCase() ==
              'true',
      blocks: parsedStringList(settingsMap['blocks']),
      namingStyle: settingsMap['namingStyle'] ?? 'numeric',
      groundFloorMode: settingsMap['groundFloorMode'] ?? 'none',
      floorLabels: parsedStringList(settingsMap['floorLabels']),
    );

    // 2. Flats
    final flatRows = await readTab('Flats');
    final flats = <FlatModel>[];
    for (int i = 1; i < flatRows.length; i++) {
      final r = flatRows[i];
      if (r.isEmpty) continue;
      final flatNo = r[0].toString();
      final hasOccupiedByCol = flatRows.first.length >= 8;
      final hasOwnerPhoneCol = flatRows.first.length >= 7;
      if (hasOccupiedByCol) {
        final occByRaw =
            (r.length > 3 ? r[3].toString() : 'OWNER').toLowerCase();
        Map<String, bool> monthOcc = {};
        Map<String, String> monthBy = {};
        if (r.length > 8 && r[8].toString().trim().isNotEmpty) {
          try {
            final decoded =
                jsonDecode(r[8].toString()) as Map<String, dynamic>;
            monthOcc = decoded.map((k, v) => MapEntry(k, v as bool));
          } catch (_) {}
        }
        if (r.length > 9 && r[9].toString().trim().isNotEmpty) {
          try {
            final decoded =
                jsonDecode(r[9].toString()) as Map<String, dynamic>;
            monthBy = decoded.map((k, v) => MapEntry(k, v.toString()));
          } catch (_) {}
        }
        final block = r.length > 10 ? r[10].toString().trim() : '';
        final floorLabel = r.length > 11 ? r[11].toString().trim() : '';
        final flatId = block.isEmpty ? flatNo : '$block-$flatNo';
        flats.add(
          FlatModel(
            id: flatId,
            flatNumber: flatNo,
            floor: int.tryParse(r.length > 1 ? r[1].toString() : '') ?? 1,
            block: block,
            floorLabel: floorLabel,
            isOccupied:
                (r.length > 2 ? r[2].toString() : 'YES').toUpperCase() != 'NO',
            occupiedBy: occByRaw == 'tenant' ? 'tenant' : 'owner',
            monthlyOccupancy: monthOcc,
            monthlyOccupiedBy: monthBy,
            ownerName: r.length > 4 ? r[4].toString() : '',
            ownerPhone: r.length > 5 ? r[5].toString() : '',
            residentName: r.length > 6 ? r[6].toString() : '',
            phone: r.length > 7 ? r[7].toString() : '',
          ),
        );
      } else {
        final block = r.length > 10 ? r[10].toString().trim() : '';
        final floorLabel = r.length > 11 ? r[11].toString().trim() : '';
        final flatId = block.isEmpty ? flatNo : '$block-$flatNo';
        flats.add(
          FlatModel(
            id: flatId,
            flatNumber: flatNo,
            floor: int.tryParse(r.length > 1 ? r[1].toString() : '') ?? 1,
            block: block,
            floorLabel: floorLabel,
            isOccupied:
                (r.length > 2 ? r[2].toString() : 'YES').toUpperCase() != 'NO',
            ownerName: r.length > 3 ? r[3].toString() : '',
            ownerPhone:
                hasOwnerPhoneCol && r.length > 4 ? r[4].toString() : '',
            residentName: hasOwnerPhoneCol
                ? (r.length > 5 ? r[5].toString() : '')
                : (r.length > 4 ? r[4].toString() : ''),
            phone: hasOwnerPhoneCol
                ? (r.length > 6 ? r[6].toString() : '')
                : (r.length > 5 ? r[5].toString() : ''),
          ),
        );
      }
    }

    // 3. Maintenance
    final maintRows = await readTab('Maintenance');
    final payments = <MaintenancePayment>[];
    for (int i = 1; i < maintRows.length; i++) {
      final r = maintRows[i];
      if (r.length < 3) continue;
      final monthKey = _normalizeMonthKey(r[0].toString());
      final flatNo = r[1].toString().trim();
      if (monthKey.isEmpty || flatNo.isEmpty) continue;
      final isPaid = r[2].toString().trim().toUpperCase() == 'PAID';
      final amt = _parseAmount(r.length > 3 ? r[3].toString() : '');
      final paidDate = r.length > 4 && r[4].toString().trim().isNotEmpty
          ? _parseFlexibleDate(r[4].toString())
          : null;
      final paidVia = r.length > 5 && r[5].toString().trim().isNotEmpty
          ? r[5].toString().trim()
          : 'UPI';
      final notes = r.length > 6 ? r[6].toString() : '';
      final matchedFlat = flats.cast<FlatModel?>().firstWhere(
            (f) => f != null && (f.id == flatNo || f.flatNumber == flatNo),
            orElse: () => null,
          );
      final resolvedId = matchedFlat?.id ?? flatNo;
      final resolvedNo = matchedFlat?.flatNumber ?? flatNo;
      payments.add(
        MaintenancePayment(
          id: '${resolvedId}_$monthKey',
          flatId: resolvedId,
          flatNumber: resolvedNo,
          monthKey: monthKey,
          amountPaid: amt,
          isPaid: isPaid,
          paidDate: paidDate,
          paidVia: paidVia,
          notes: notes,
        ),
      );
    }

    // 4. Expenses
    final expRows = await readTab('Expenses');
    final expenses = <ExpenseModel>[];
    for (int i = 1; i < expRows.length; i++) {
      final r = expRows[i];
      if (r.length < 5) continue;
      expenses.add(
        ExpenseModel(
          id: r[0].toString().trim(),
          date: _parseFlexibleDate(r[1].toString()) ?? DateTime.now(),
          title: r[2].toString(),
          category: ExpenseCategory.fromName(r[3].toString()),
          amount: _parseAmount(r[4].toString()),
          paidTo: r.length > 5 ? r[5].toString() : '',
          paidVia: r.length > 6 && r[6].toString().trim().isNotEmpty
              ? r[6].toString().trim()
              : 'UPI',
          notes: r.length > 7 ? r[7].toString() : '',
          exigencyFundId: r.length > 8 && r[8].toString().trim().isNotEmpty
              ? r[8].toString().trim()
              : null,
        ),
      );
    }

    // 5. Exigency Funds
    final indexRows = await readTab('Exigency_Index');
    final exigencyFunds = <ExigencyFund>[];
    for (int i = 1; i < indexRows.length; i++) {
      final r = indexRows[i];
      if (r.length < 3) continue;
      final id = r[0].toString();
      final title = r[1].toString();
      final sheetName = r[2].toString();
      final desc = r.length > 3 ? r[3].toString() : '';
      final amtPerFlat =
          double.tryParse(r.length > 4 ? r[4].toString() : '') ?? 0;
      final createdAt = r.length > 5
          ? (DateTime.tryParse(r[5].toString()) ?? DateTime.now())
          : DateTime.now();

      final fundRows = await readTab(sheetName);
      final fundPayments = <ExigencyFlatPayment>[];
      for (int j = 1; j < fundRows.length; j++) {
        final fr = fundRows[j];
        if (fr.isEmpty) continue;
        final flatNo = fr[0].toString();
        final isPaid =
            (fr.length > 1 ? fr[1].toString() : '').toUpperCase() == 'PAID';
        final amtPaid =
            double.tryParse(fr.length > 2 ? fr[2].toString() : '') ??
                (isPaid ? amtPerFlat : 0);
        final paidDate = fr.length > 3 && fr[3].toString().isNotEmpty
            ? DateTime.tryParse(fr[3].toString())
            : null;
        final paidVia = fr.length > 4 && fr[4].toString().isNotEmpty
            ? fr[4].toString()
            : 'UPI';
        fundPayments.add(
          ExigencyFlatPayment(
            flatId: flatNo,
            flatNumber: flatNo,
            isPaid: isPaid,
            amountPaid: amtPaid,
            paidDate: paidDate,
            paidVia: paidVia,
          ),
        );
      }

      exigencyFunds.add(
        ExigencyFund(
          id: id,
          title: title,
          description: desc,
          amountPerFlat: amtPerFlat,
          createdAt: createdAt,
          payments: fundPayments,
        ),
      );
    }

    // 6. Important Contacts
    final contactRows = await readTab('Important_Contacts');
    final contacts = <ImportantContact>[];
    for (int i = 1; i < contactRows.length; i++) {
      final r = contactRows[i];
      if (r.length < 4) continue;
      contacts.add(
        ImportantContact(
          id: r[0].toString().trim(),
          name: r[1].toString(),
          category: r[2].toString(),
          phone: r[3].toString(),
          notes: r.length > 4 ? r[4].toString() : '',
        ),
      );
    }

    await _saveLastSyncTime();
    return RestoredBackupData(
      settings: settings,
      flats: flats,
      payments: payments,
      expenses: expenses,
      exigencyFunds: exigencyFunds,
      contacts: contacts,
    );
  }

  String _normalizeMonthKey(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    if (RegExp(r'^\d{4}-\d{2}$').hasMatch(s)) return s;
    final parsed = _parseFlexibleDate(s);
    if (parsed != null) {
      return DateFormat('yyyy-MM').format(parsed);
    }
    return s;
  }

  DateTime? _parseFlexibleDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    for (final pattern in const [
      'MM/dd/yyyy',
      'dd/MM/yyyy',
      'M/d/yyyy',
      'd/M/yyyy',
      'dd-MM-yyyy',
      'dd MMM yyyy',
      'MMM yyyy',
      'MMMM yyyy',
      'MMM-yy',
      'MMM-yyyy',
    ]) {
      try {
        return DateFormat(pattern).parseLoose(s);
      } catch (_) {}
    }
    return null;
  }

  double _parseAmount(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(cleaned) ?? 0;
  }
}
