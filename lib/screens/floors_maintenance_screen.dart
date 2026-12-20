import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/edit_flat_dialog.dart';
import '../widgets/floor_grid_widget.dart';
import '../widgets/month_picker_dialog.dart';
import '../widgets/record_payment_sheet.dart';

class FloorsMaintenanceScreen extends StatefulWidget {
  const FloorsMaintenanceScreen({super.key});

  @override
  State<FloorsMaintenanceScreen> createState() =>
      _FloorsMaintenanceScreenState();
}

class _FloorsMaintenanceScreenState extends State<FloorsMaintenanceScreen> {
  bool _descendingFloors = false;
  String? _selectedBlock;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final blocks = provider.availableBlocks;
    final activeBlock =
        (_selectedBlock != null && blocks.contains(_selectedBlock))
            ? _selectedBlock
            : null;
    final blocksToRender =
        blocks.isEmpty ? <String?>[null] : (activeBlock != null ? [activeBlock] : blocks.cast<String?>());

    List<int> orderedFloors(String? block) {
      final list = provider.getFloorsForBlock(block);
      return _descendingFloors ? list.reversed.toList() : list;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Maintenance Tracker',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Share Report',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              Share.share(provider.buildMaintenanceReport());
            },
          ),
          IconButton(
            tooltip: _descendingFloors ? 'Order: Floor 5 to 1' : 'Order: Floor 1 to 5',
            icon: const Icon(Icons.swap_vert),
            onPressed: () =>
                setState(() => _descendingFloors = !_descendingFloors),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Month selector
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () {
                      final m = provider.selectedMonth;
                      provider.setSelectedMonth(DateTime(m.year, m.month - 1));
                    },
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      final picked = await showMonthPickerDialog(
                        context,
                        provider.selectedMonth,
                      );
                      if (picked != null) {
                        provider.setSelectedMonth(picked);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        CurrencyFormatter.formatMonthYear(
                          provider.selectedMonth,
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: provider.isCurrentMonth
                        ? null
                        : () {
                            final m = provider.selectedMonth;
                            provider.setSelectedMonth(
                              DateTime(m.year, m.month + 1),
                            );
                          },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Summary + Share Report & Mark All Paid actions
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Metric(
                        label: 'Collected',
                        value: CurrencyFormatter.format(
                          provider.monthlyCollectedMaintenance,
                        ),
                        color: const Color(0xFF16A34A),
                      ),
                      _Metric(
                        label: 'Pending',
                        value: CurrencyFormatter.format(
                          provider.monthlyPendingMaintenance,
                        ),
                        color: const Color(0xFFDC2626),
                      ),
                      _Metric(
                        label: 'Paid Flats',
                        value:
                            '${provider.monthlyPaidCount}/${provider.flats.length}',
                        color: const Color(0xFF1E3A8A),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Share.share(provider.buildMaintenanceReport());
                          },
                          icon: const Icon(Icons.share_outlined, size: 18),
                          label: const Text('Share Report'),
                        ),
                      ),
                      if (!provider.isViewerMode) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1E3A8A),
                            ),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Mark All as Paid?'),
                                  content: Text(
                                    'Mark all remaining flats as paid for ${CurrencyFormatter.formatMonthYear(provider.selectedMonth)}?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () {
                                        provider.markAllMonthAsPaid();
                                        Navigator.pop(context);
                                      },
                                      child: const Text('Confirm'),
                                    ),
                                  ],
                                ),
                              );
                            },
                            icon: const Icon(Icons.done_all, size: 18),
                            label: const Text('Mark All Paid'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (blocks.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All Blocks'),
                    selected: activeBlock == null,
                    onSelected: (_) => setState(() => _selectedBlock = null),
                  ),
                  const SizedBox(width: 8),
                  for (final b in blocks) ...[
                    ChoiceChip(
                      label: Text(b),
                      selected: activeBlock == b,
                      onSelected: (_) => setState(() => _selectedBlock = b),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          for (final block in blocksToRender) ...[
            if (block != null && blocks.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
                child: Text(
                  block,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            for (final floor in orderedFloors(block))
              FloorGridWidget(
                floor: floor,
                blockName: block,
                floorLabel: provider.floorLabelFor(floor, block),
                flats: provider.getFlatsForFloor(floor, block: block),
                provider: provider,
                onFlatTap: (flat) {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => RecordPaymentSheet(
                      flat: flat,
                      expectedAmount: provider.expectedFeeForFlat(flat),
                      existingPayment: provider.getPaymentForFlat(flat.id),
                      month: provider.selectedMonth,
                      onSave: (amt, isPaid, paidVia, notes, paidDate) {
                        provider.recordMaintenancePayment(
                          flat: flat,
                          amount: amt,
                          isPaid: isPaid,
                          paidVia: paidVia,
                          notes: notes,
                          paidDate: paidDate,
                        );
                      },
                    ),
                  );
                },
                onFlatLongPress: provider.isViewerMode
                    ? (_) {}
                    : (flat) {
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
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Metric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
