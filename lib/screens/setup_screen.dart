import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/apartment_provider.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController(text: 'My Apartment');
  final _floorsCtrl = TextEditingController(text: '5');
  final _flatsPerFloorCtrl = TextEditingController(text: '4');
  final _occupiedRateCtrl = TextEditingController(text: '1500');
  final _vacantRateCtrl = TextEditingController(text: '1000');
  final _openingBalanceCtrl = TextEditingController(text: '0');
  final _blocksCtrl = TextEditingController();
  String _namingStyle = 'numeric';
  String _groundFloorMode = 'none';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _floorsCtrl.dispose();
    _flatsPerFloorCtrl.dispose();
    _occupiedRateCtrl.dispose();
    _vacantRateCtrl.dispose();
    _openingBalanceCtrl.dispose();
    _blocksCtrl.dispose();
    super.dispose();
  }

  List<String> get _parsedBlocks => _blocksCtrl.text
      .split(',')
      .map((b) => b.trim())
      .where((b) => b.isNotEmpty)
      .toList();

  String _previewText() {
    final floors = (int.tryParse(_floorsCtrl.text.trim()) ?? 5).clamp(1, 50);
    final units =
        (int.tryParse(_flatsPerFloorCtrl.text.trim()) ?? 4).clamp(1, 30);
    final startFloor =
        (_groundFloorMode == 'gf' || _groundFloorMode == 'cellar_then_gf')
            ? 0
            : 1;
    final sampleLines = <String>[];
    final maxShow = floors < 3 ? floors : 3;
    for (int i = 0; i < maxShow; i++) {
      final f = startFloor + i;
      final label = ApartmentProvider.defaultFloorLabel(
        f,
        _groundFloorMode,
        _namingStyle,
      );
      final flats = List.generate(
        units < 3 ? units : 3,
        (u) => ApartmentProvider.defaultFlatNumber(
          floor: f,
          unit: u + 1,
          namingStyle: _namingStyle,
          groundFloorMode: _groundFloorMode,
        ),
      );
      final suffix = units > 3 ? ', ...' : '';
      sampleLines.add('$label: ${flats.join(', ')}$suffix');
    }
    if (floors > 3) sampleLines.add('...');
    final blocks = _parsedBlocks;
    final blockPrefix =
        blocks.isEmpty ? 'Single Building' : 'Blocks: ${blocks.join(', ')}';
    return '$blockPrefix\n${sampleLines.join('\n')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/app_icon.png',
                      width: 72,
                      height: 72,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'Maintenance Tracker',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Configure your apartment society to get started',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Apartment / Society Name *',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _floorsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Total Floors',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _flatsPerFloorCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Flats / Floor',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _occupiedRateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Occupied Rate (₹)',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _vacantRateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Vacant Rate (₹)',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _openingBalanceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Current Opening Balance (₹) *',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _blocksCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Blocks / Towers (Optional)',
                    hintText: 'e.g. Block A, Block B (leave blank for single)',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Flat Numbering Style',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('101, 102, 201...'),
                        selected: _namingStyle == 'numeric',
                        onSelected: (_) =>
                            setState(() => _namingStyle = 'numeric'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('GF1, FF1, SF1...'),
                        selected: _namingStyle == 'floor_prefix',
                        onSelected: (_) =>
                            setState(() => _namingStyle = 'floor_prefix'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Ground Floor Convention',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Starts at 1st Floor'),
                      selected: _groundFloorMode == 'none',
                      onSelected: (_) =>
                          setState(() => _groundFloorMode = 'none'),
                    ),
                    ChoiceChip(
                      label: const Text('Ground = GF'),
                      selected: _groundFloorMode == 'gf',
                      onSelected: (_) =>
                          setState(() => _groundFloorMode = 'gf'),
                    ),
                    ChoiceChip(
                      label: const Text('Ground = Cellar, 1st = GF'),
                      selected: _groundFloorMode == 'cellar_then_gf',
                      onSelected: (_) =>
                          setState(() => _groundFloorMode = 'cellar_then_gf'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Layout Preview',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _previewText(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1E293B),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (!_formKey.currentState!.validate()) return;
                      await context.read<ApartmentProvider>().createSettings(
                            apartmentName: _nameCtrl.text.trim(),
                            totalFloors:
                                int.tryParse(_floorsCtrl.text.trim()) ?? 5,
                            flatsPerFloor:
                                int.tryParse(_flatsPerFloorCtrl.text.trim()) ??
                                    4,
                            occupiedRate:
                                double.tryParse(_occupiedRateCtrl.text.trim()) ??
                                    1500,
                            vacantRate:
                                double.tryParse(_vacantRateCtrl.text.trim()) ??
                                    1000,
                            openingBalance: double.tryParse(
                                  _openingBalanceCtrl.text.trim(),
                                ) ??
                                0,
                            blocks: _parsedBlocks,
                            namingStyle: _namingStyle,
                            groundFloorMode: _groundFloorMode,
                          );
                    },
                    child: const Text(
                      'Launch Maintenance App',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      final provider = context.read<ApartmentProvider>();
                      final connected = await provider.connectGoogle();
                      if (!connected) {
                        if (context.mounted && provider.syncError != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Google Sign-In failed: ${provider.syncError}',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      final ok = await provider.restoreFromSheets();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Backup restored from Google Sheets!'
                                  : 'Restore failed: ${provider.syncError ?? 'No backup found'}',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.cloud_download_outlined),
                    label: const Text(
                      'Restore from Google Sheets',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _showJoinInviteDialog(context),
                    icon: const Icon(Icons.link),
                    label: const Text(
                      'Join as Resident (Invite Link)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showJoinInviteDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Join with Invite Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste the invite link or Spreadsheet ID shared by your society admin to view details in read-only mode.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'Invite Link or Sheet ID',
                hintText: 'aptmaint://join?sheet=...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
            ),
            onPressed: () async {
              final input = ctrl.text.trim();
              if (input.isEmpty) return;
              Navigator.pop(dialogCtx);
              final provider = context.read<ApartmentProvider>();
              final ok = await provider.joinWithInvite(input);
              if (context.mounted && !ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Failed to join: ${provider.syncError ?? 'Check invite link'}',
                    ),
                  ),
                );
              }
            },
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }
}
