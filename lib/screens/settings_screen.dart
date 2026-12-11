import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import '../utils/phone_helper.dart';
import '../widgets/edit_balance_dialog.dart';
import '../widgets/edit_flat_dialog.dart';
import 'important_contacts_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final settings = provider.settings;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!provider.isViewerMode) ...[
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.apartment),
                    title: const Text('Apartment / Society Name'),
                    subtitle: Text(settings.apartmentName),
                    trailing: const Icon(Icons.edit, size: 18),
                    onTap: () => _editName(context, provider),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.currency_rupee),
                    title: const Text('Monthly Maintenance Rates'),
                    subtitle: Text(
                      'Occupied: ${CurrencyFormatter.format(settings.occupiedRate)}  •  Vacant: ${CurrencyFormatter.format(settings.vacantRate)}',
                    ),
                    trailing: const Icon(Icons.edit, size: 18),
                    onTap: () => _editRates(context, provider),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Current Opening Balance'),
                    subtitle: Text(
                      CurrencyFormatter.format(settings.openingBalance),
                    ),
                    trailing: const Icon(Icons.edit, size: 18),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => EditBalanceDialog(
                          initialBalance: settings.openingBalance,
                          onSave: provider.updateOpeningBalance,
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.contacts_outlined),
                    title: const Text('Flats & Resident Directory'),
                    subtitle: const Text(
                      'Store resident names, phone numbers & occupancy',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const _ResidentDirectoryScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else ...[
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: ListTile(
                leading: const Icon(Icons.contacts_outlined),
                title: const Text('Flats & Resident Directory'),
                subtitle: const Text('View flat occupancy & contact info'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const _ResidentDirectoryScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
          ],
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.contact_phone_outlined,
                color: Color(0xFF1E3A8A),
              ),
              title: const Text('Important Contacts'),
              subtitle: Text(
                'Electrician, Plumber, Lift Maintenance (${provider.contacts.length} saved)',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ImportantContactsScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          _GoogleSheetsCard(provider: provider),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: ListTile(
              leading: const Icon(Icons.share_outlined, color: Color(0xFF1E3A8A)),
              title: const Text('Reports & Sharing'),
              subtitle: const Text(
                'Send formatted report via WhatsApp or SMS to flat owners',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Share.share(provider.buildMaintenanceReport());
              },
            ),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: ListTile(
              leading: const Icon(Icons.delete_forever, color: Color(0xFFDC2626)),
              title: Text(
                provider.isViewerMode
                    ? 'Leave Society (Exit View-Only Mode)'
                    : 'Reset All App Data',
                style: const TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                provider.isViewerMode
                    ? 'Clear local cache & return to welcome screen'
                    : 'Clear all flats, payments, expenses & funds',
              ),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(
                      provider.isViewerMode
                          ? 'Leave Society?'
                          : 'Reset All App Data?',
                    ),
                    content: Text(
                      provider.isViewerMode
                          ? 'This will exit view-only mode on this device. You can rejoin anytime using the invite link.'
                          : 'This will permanently erase all saved flats, payments, expenses, and exigency funds.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                        ),
                        onPressed: () {
                          provider.resetAllData();
                          Navigator.pop(context);
                        },
                        child: const Text('Reset Everything'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Apartment Maintenance Manager v2.0.0',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ),
        ],
      ),
    );
  }

  void _editName(BuildContext context, ApartmentProvider provider) {
    final ctrl = TextEditingController(text: provider.settings.apartmentName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Society Name'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                provider.saveSettings(
                  provider.settings.copyWith(apartmentName: ctrl.text.trim()),
                );
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editRates(BuildContext context, ApartmentProvider provider) {
    final occCtrl = TextEditingController(
      text: provider.settings.occupiedRate.toStringAsFixed(0),
    );
    final vacCtrl = TextEditingController(
      text: provider.settings.vacantRate.toStringAsFixed(0),
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Maintenance Fee Rates'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: occCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Occupied Rate (₹)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: vacCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Vacant Rate (₹)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              provider.saveSettings(
                provider.settings.copyWith(
                  occupiedRate: double.tryParse(occCtrl.text.trim()) ??
                      provider.settings.occupiedRate,
                  vacantRate: double.tryParse(vacCtrl.text.trim()) ??
                      provider.settings.vacantRate,
                ),
              );
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _GoogleSheetsCard extends StatelessWidget {
  final ApartmentProvider provider;

  const _GoogleSheetsCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final user = provider.googleUser;
    final isConnected = user != null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.table_chart_outlined,
                    color: Color(0xFF15803D),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Google Sheets Backup & Sync',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Auto-logs Maintenance, Expenses & Exigency sheets',
                        style: TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (provider.isViewerMode) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.visibility_outlined,
                      color: Color(0xFF1E3A8A),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Resident View-Only Mode',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'Auto-syncing from Sheet ID (No sign-in required)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.lastSyncTime != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Last synced: ${CurrencyFormatter.formatDate(provider.lastSyncTime!)} '
                  '${provider.lastSyncTime!.hour.toString().padLeft(2, '0')}:'
                  '${provider.lastSyncTime!.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: provider.isSyncing
                      ? null
                      : () => _confirmRestore(context, provider),
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Refresh Data Now'),
                ),
              ),
            ] else if (!isConnected) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                  ),
                  onPressed: provider.isSyncing
                      ? null
                      : () async {
                          final ok = await provider.connectGoogle();
                          if (context.mounted &&
                              !ok &&
                              provider.syncError != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Google Sign-In failed: ${provider.syncError}',
                                ),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.login, size: 18),
                  label: const Text('Connect Google Account'),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user,
                      color: Color(0xFF16A34A),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName ?? 'Connected',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            user.email,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: provider.isSyncing
                          ? null
                          : () => provider.disconnectGoogle(),
                      child: const Text('Disconnect'),
                    ),
                  ],
                ),
              ),
              if (provider.lastSyncTime != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Last synced: ${CurrencyFormatter.formatDate(provider.lastSyncTime!)} '
                  '${provider.lastSyncTime!.hour.toString().padLeft(2, '0')}:'
                  '${provider.lastSyncTime!.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
              if (provider.syncError != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Sync error: ${provider.syncError}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  if (!provider.isViewerMode) ...[
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                        ),
                        onPressed: provider.isSyncing
                            ? null
                            : () async {
                                final ok = await provider.syncNowToSheets();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Synced all data to Google Sheets!'
                                            : 'Sync failed: ${provider.syncError ?? ''}',
                                      ),
                                    ),
                                  );
                                }
                              },
                        icon: provider.isSyncing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.cloud_upload_outlined, size: 17),
                        label: const Text('Sync Now'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: provider.isSyncing
                          ? null
                          : () => _confirmRestore(context, provider),
                      icon: const Icon(Icons.cloud_download_outlined, size: 17),
                      label: Text(
                        provider.isViewerMode ? 'Refresh Data' : 'Restore',
                      ),
                    ),
                  ),
                ],
              ),
              if (!provider.isViewerMode) ...[
                const SizedBox(height: 10),
                if (provider.spreadsheetId != null &&
                    provider.spreadsheetId!.isNotEmpty)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final sheetId = provider.spreadsheetId!;
                      await Clipboard.setData(ClipboardData(text: sheetId));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Sheet ID copied! Share it with residents to join.',
                            ),
                          ),
                        );
                      }
                      // Ensure viewer read-only permission is enabled on Drive.
                      provider.createViewerInviteLink();
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.key_outlined,
                            size: 18,
                            color: Color(0xFF1E3A8A),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Resident Sheet ID (Tap to copy)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  provider.spreadsheetId!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.copy,
                            size: 18,
                            color: Color(0xFF1E3A8A),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: provider.isSyncing
                          ? null
                          : () async {
                              final link =
                                  await provider.createViewerInviteLink();
                              if (!context.mounted) return;
                              final sheetId = provider.spreadsheetId;
                              if (link == null || sheetId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Failed to generate Sheet ID: ${provider.syncError ?? ''}',
                                    ),
                                  ),
                                );
                                return;
                              }
                              await Clipboard.setData(
                                ClipboardData(text: sheetId),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Sheet ID generated & copied!',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.copy, size: 17),
                      label: const Text('Generate & Copy Resident Sheet ID'),
                    ),
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                    ),
                    onPressed: provider.isSyncing
                        ? null
                        : () async {
                            final link =
                                await provider.createViewerInviteLink();
                            if (!context.mounted) return;
                            final sheetId = provider.spreadsheetId;
                            if (link == null || sheetId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Invite failed: ${provider.syncError ?? ''}',
                                  ),
                                ),
                              );
                              return;
                            }
                            final webUrl =
                                'https://oprasannakumar.github.io/apartment-maintenance-app/?sheet=$sheetId';
                            Share.share(
                              'View ${provider.settings.apartmentName} Maintenance, Expenses & Contacts:\n\n'
                              '$webUrl\n\n'
                              'Open the link above to either use Web-Only Mode or Download the Android App.\n'
                              'Sheet ID: $sheetId',
                            );
                          },
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Share Resident Invite'),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _confirmRestore(BuildContext context, ApartmentProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore from Google Sheets?'),
        content: const Text(
          'This will replace your current local app data with the backup stored in Google Sheets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final ok = await provider.restoreFromSheets();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Data restored from Google Sheets!'
                          : 'Restore failed: ${provider.syncError ?? ''}',
                    ),
                  ),
                );
              }
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}

class _ResidentDirectoryScreen extends StatelessWidget {
  const _ResidentDirectoryScreen();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final flats = [...provider.flats]
      ..sort((a, b) => a.flatNumber.compareTo(b.flatNumber));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Flats & Resident Directory',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: flats.length,
        itemBuilder: (context, index) {
          final flat = flats[index];
          final isTenant = flat.isTenantOccupied;
          final titleParts = <String>[];
          if (flat.ownerName.isNotEmpty) {
            titleParts.add('Owner: ${flat.ownerName}');
          }
          if (isTenant && flat.residentName.isNotEmpty) {
            titleParts.add('Tenant: ${flat.residentName}');
          }
          final titleName = titleParts.isNotEmpty
              ? titleParts.join(' • ')
              : (isTenant
                  ? 'Occupied by Tenant'
                  : (flat.isOccupied ? 'Occupied by Owner' : 'Vacant'));
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: flat.isOccupied
                            ? const Color(0xFFEFF6FF)
                            : const Color(0xFFF3E8FF),
                        child: Text(
                          flat.flatNumber,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: flat.isOccupied
                                ? const Color(0xFF1E3A8A)
                                : const Color(0xFF7E22CE),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titleName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            if (!provider.shouldHidePhones) ...[
                              Text(
                                flat.ownerPhone.isNotEmpty
                                    ? 'Owner: ${flat.ownerPhone}'
                                    : 'Owner phone: Not set',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              if (isTenant)
                                Text(
                                  flat.phone.isNotEmpty
                                      ? 'Resident: ${flat.phone}'
                                      : 'Resident phone: Not set',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      if (!provider.isViewerMode)
                        IconButton(
                          tooltip: 'Edit Flat',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => EditFlatDialog(
                                flat: flat,
                                onSave: provider.updateFlat,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  if (!provider.shouldHidePhones &&
                      (flat.ownerPhone.isNotEmpty ||
                          (isTenant && flat.phone.isNotEmpty))) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (flat.ownerPhone.isNotEmpty)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => PhoneHelper.callNumber(
                                context,
                                flat.ownerPhone,
                              ),
                              icon: const Icon(
                                Icons.call,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                              label: const Text('Call Owner'),
                            ),
                          ),
                        if (flat.ownerPhone.isNotEmpty &&
                            isTenant &&
                            flat.phone.isNotEmpty)
                          const SizedBox(width: 8),
                        if (isTenant && flat.phone.isNotEmpty)
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                              ),
                              onPressed: () => PhoneHelper.callNumber(
                                context,
                                flat.phone,
                              ),
                              icon: const Icon(Icons.call, size: 16),
                              label: const Text('Call Resident'),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
