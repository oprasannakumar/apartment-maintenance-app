import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/exigency_model.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/create_exigency_dialog.dart';
import '../widgets/flat_tile_widget.dart';

class ExigencyScreen extends StatelessWidget {
  const ExigencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final funds = provider.exigencyFunds;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Exigency Collections',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: funds.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No Active Exigency Funds',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Need extra emergency funds for borewell repair, lift replacement, painting, or festive contributions? Create an ad-hoc collection drive for all ${provider.flats.length} flats.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              itemCount: funds.length,
              itemBuilder: (context, index) => _ExigencyCard(fund: funds[index]),
            ),
      floatingActionButton: provider.isViewerMode
          ? null
          : FloatingActionButton.extended(
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => CreateExigencyDialog(
              onCreate: (title, desc, amount) {
                provider.createExigencyFund(
                  title: title,
                  description: desc,
                  amountPerFlat: amount,
                );
              },
            ),
          );
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('New Exigency Fund'),
      ),
    );
  }
}

class _ExigencyCard extends StatefulWidget {
  final ExigencyFund fund;

  const _ExigencyCard({required this.fund});

  @override
  State<_ExigencyCard> createState() => _ExigencyCardState();
}

class _ExigencyCardState extends State<_ExigencyCard> {
  bool _showChecklist = true;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final fund = widget.fund;
    final pct = (fund.progress * 100).round();
    final spent = provider.getExigencySpent(fund.id);
    final remaining = fund.collectedAmount - spent;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    fund.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Share Report',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.share_outlined,
                    color: Color(0xFF1E3A8A),
                  ),
                  onPressed: () {
                    Share.share(provider.buildExigencyReport(fund));
                  },
                ),
                if (!provider.isViewerMode)
                  IconButton(
                    tooltip: 'Delete Fund',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline,
                      color: Colors.grey.shade500,
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Delete Exigency Fund?'),
                          content: Text(
                            'Exigency fund "${fund.title}" will be permanently removed.',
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
                                provider.deleteExigencyFund(fund.id);
                                Navigator.pop(context);
                              },
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
            if (fund.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                fund.description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _FundStat(
                  label: 'Rate Per Flat',
                  value: CurrencyFormatter.format(fund.amountPerFlat),
                  color: const Color(0xFF1E3A8A),
                ),
                _FundStat(
                  label: 'Collected',
                  value: CurrencyFormatter.format(fund.collectedAmount),
                  color: const Color(0xFF16A34A),
                ),
                _FundStat(
                  label: 'Total Target',
                  value: CurrencyFormatter.format(fund.totalTarget),
                  color: Colors.black87,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Spent: ${CurrencyFormatter.format(spent)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  Text(
                    'Remaining: ${CurrencyFormatter.format(remaining)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: remaining >= 0
                          ? const Color(0xFF1E3A8A)
                          : const Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: fund.progress,
                minHeight: 7,
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF15803D),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${fund.paidCount} / ${fund.totalFlats} Flats Paid ($pct%)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Created: ${CurrencyFormatter.formatDate(fund.createdAt)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const Divider(height: 20),
            InkWell(
              onTap: () => setState(() => _showChecklist = !_showChecklist),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _showChecklist
                          ? 'Hide Flats Checklist'
                          : 'Show Flats Checklist',
                      style: const TextStyle(
                        color: Color(0xFF1E3A8A),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _showChecklist
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: const Color(0xFF1E3A8A),
                    ),
                  ],
                ),
              ),
            ),
            if (_showChecklist) ...[
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: fund.payments.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.98,
                ),
                itemBuilder: (context, idx) {
                  final p = fund.payments[idx];
                  return FlatTileWidget(
                    flatNumber: p.flatNumber,
                    isPaid: p.isPaid,
                    onTap: provider.isViewerMode
                        ? () {}
                        : () {
                            provider.toggleExigencyPayment(fund.id, p.flatId);
                          },
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FundStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FundStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
