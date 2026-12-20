import 'package:flutter/material.dart';
import '../models/flat_model.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import 'flat_tile_widget.dart';

class FloorGridWidget extends StatelessWidget {
  final int floor;
  final String? floorLabel;
  final String? blockName;
  final List<FlatModel> flats;
  final ApartmentProvider provider;
  final void Function(FlatModel flat) onFlatTap;
  final void Function(FlatModel flat) onFlatLongPress;

  const FloorGridWidget({
    super.key,
    required this.floor,
    this.floorLabel,
    this.blockName,
    required this.flats,
    required this.provider,
    required this.onFlatTap,
    required this.onFlatLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final paidOnFloor = flats.where((f) {
      final p = provider.getPaymentForFlat(f.id);
      return p != null && p.isPaid;
    }).length;
    final allPaid = paidOnFloor == flats.length && flats.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ((floorLabel != null && floorLabel!.isNotEmpty)
                                ? floorLabel!
                                : provider.floorLabelFor(floor, blockName))
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E40AF),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${flats.length} Flats)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: allPaid
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$paidOnFloor / ${flats.length} Paid',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: allPaid
                          ? const Color(0xFF15803D)
                          : const Color(0xFFDC2626),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: flats.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1.08,
              ),
              itemBuilder: (context, index) {
                final flat = flats[index];
                final monthKey =
                    CurrencyFormatter.monthKey(provider.selectedMonth);
                final isOccupiedThisMonth = flat.isOccupiedForMonth(monthKey);
                final isTenantThisMonth =
                    flat.isTenantOccupiedForMonth(monthKey);
                final payment = provider.getPaymentForFlat(flat.id);
                final isPaid = payment?.isPaid ?? false;
                final rate = provider.expectedFeeForFlat(flat).round();
                final sub = !isOccupiedThisMonth
                    ? 'Vacant'
                    : (isTenantThisMonth
                        ? (flat.residentName.isNotEmpty
                            ? flat.residentName
                            : 'Tenant')
                        : (flat.ownerName.isNotEmpty
                            ? flat.ownerName
                            : 'Owner'));
                final rateTag =
                    '₹$rate • ${isOccupiedThisMonth ? 'Occ' : 'Vac'}';

                return FlatTileWidget(
                  flatNumber: flat.flatNumber,
                  isPaid: isPaid,
                  subtitle: sub,
                  rateLabel: rateTag,
                  isVacantRate: !isOccupiedThisMonth,
                  onTap: () => onFlatTap(flat),
                  onLongPress: () => onFlatLongPress(flat),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
