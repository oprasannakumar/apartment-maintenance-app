import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/flat_model.dart';
import '../models/maintenance_payment.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import '../utils/phone_helper.dart';
import 'edit_flat_dialog.dart';

class RecordPaymentSheet extends StatefulWidget {
  final FlatModel flat;
  final double expectedAmount;
  final MaintenancePayment? existingPayment;
  final DateTime month;
  final void Function(
    double amount,
    bool isPaid,
    String paidVia,
    String notes,
    DateTime paidDate,
  ) onSave;

  const RecordPaymentSheet({
    super.key,
    required this.flat,
    required this.expectedAmount,
    this.existingPayment,
    required this.month,
    required this.onSave,
  });

  @override
  State<RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<RecordPaymentSheet> {
  late TextEditingController _amountCtrl;
  late TextEditingController _notesCtrl;
  late String _paidVia;
  late bool _isOccupied;
  late String _occupiedBy;
  late bool _isPaid;
  late DateTime _paidDate;

  @override
  void initState() {
    super.initState();
    final monthKey = CurrencyFormatter.monthKey(widget.month);
    _isOccupied = widget.flat.isOccupiedForMonth(monthKey);
    _occupiedBy = widget.flat.occupiedByForMonth(monthKey);
    _isPaid = widget.existingPayment?.isPaid ?? true;
    final initialAmount = widget.existingPayment?.isPaid == true
        ? widget.existingPayment!.amountPaid
        : widget.expectedAmount;
    _amountCtrl = TextEditingController(
      text: initialAmount.toStringAsFixed(0),
    );
    _notesCtrl = TextEditingController(
      text: widget.existingPayment?.notes ?? '',
    );
    _paidVia = widget.existingPayment?.paidVia ?? 'UPI';
    _paidDate = widget.existingPayment?.paidDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ApartmentProvider>();
    final prevMonth = DateTime(widget.month.year, widget.month.month - 1);
    final prevMonthKey = CurrencyFormatter.monthKey(prevMonth);
    final prevOccupied = widget.flat.isOccupiedForMonth(prevMonthKey);
    final activeRate = widget.expectedAmount;
    final isTenant = _isOccupied && _occupiedBy == 'tenant';

    final latestFlat = provider.getFlatById(widget.flat.id) ?? widget.flat;
    final headerParts = <String>[];
    if (latestFlat.ownerName.isNotEmpty) {
      headerParts.add('Owner: ${latestFlat.ownerName}');
    }
    if (isTenant && latestFlat.residentName.isNotEmpty) {
      headerParts.add('Tenant: ${latestFlat.residentName}');
    } else if (headerParts.isEmpty) {
      headerParts.add(
        isTenant
            ? 'Occupied by Tenant'
            : (_isOccupied ? 'Occupied by Owner' : 'Vacant Flat'),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.apartment,
                    color: Color(0xFF1E3A8A),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flat ${widget.flat.displayLabel} • ${widget.flat.effectiveFloorLabel}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        headerParts.join(' • '),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!provider.isViewerMode)
                  IconButton(
                    tooltip: 'Edit Flat Details',
                    icon: const Icon(Icons.edit_note),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => EditFlatDialog(
                          flat: widget.flat,
                          onSave: (updated) {
                            provider.updateFlat(updated);
                            setState(() {
                              _isOccupied = updated.isOccupied;
                              _occupiedBy = updated.occupiedBy;
                            });
                          },
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            // Occupied Flat toggle card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.group,
                        color: Color(0xFF1E40AF),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_isOccupied ? 'Occupied' : 'Vacant'} in ${CurrencyFormatter.formatShortMonthYear(widget.month)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                            Text(
                              'Fee (${CurrencyFormatter.format(activeRate)}/mo) based on ${CurrencyFormatter.formatShortMonthYear(prevMonth)}: ${prevOccupied ? 'Occupied' : 'Vacant'}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isOccupied,
                        activeThumbColor: const Color(0xFF1E3A8A),
                        onChanged: provider.isViewerMode
                            ? null
                            : (val) {
                                setState(() {
                                  _isOccupied = val;
                                });
                                provider.updateFlatMonthOccupancy(
                                  widget.flat,
                                  isOccupied: val,
                                  month: widget.month,
                                );
                              },
                      ),
                    ],
                  ),
                  if (_isOccupied) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            label: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Occupied by Owner',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            selected: _occupiedBy == 'owner',
                            selectedColor: const Color(0xFFDBEAFE),
                            onSelected: provider.isViewerMode
                                ? null
                                : (_) {
                                    setState(() => _occupiedBy = 'owner');
                                    provider.updateFlatMonthOccupancy(
                                      widget.flat,
                                      occupiedBy: 'owner',
                                      month: widget.month,
                                    );
                                  },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            label: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Occupied by Tenant',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            selected: _occupiedBy == 'tenant',
                            selectedColor: const Color(0xFFDBEAFE),
                            onSelected: provider.isViewerMode
                                ? null
                                : (_) {
                                    setState(() => _occupiedBy = 'tenant');
                                    provider.updateFlatMonthOccupancy(
                                      widget.flat,
                                      occupiedBy: 'tenant',
                                      month: widget.month,
                                    );
                                  },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Payment Status toggle card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _isPaid
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isPaid
                      ? const Color(0xFF86EFAC)
                      : const Color(0xFFFECACA),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isPaid ? Icons.check_circle : Icons.pending_actions,
                    color: _isPaid
                        ? const Color(0xFF15803D)
                        : const Color(0xFFDC2626),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Payment Status: ${_isPaid ? 'PAID' : 'PENDING'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: _isPaid
                            ? const Color(0xFF15803D)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  Switch(
                    value: _isPaid,
                    activeThumbColor: const Color(0xFF15803D),
                    onChanged: provider.isViewerMode
                        ? null
                        : (val) => setState(() => _isPaid = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountCtrl,
              readOnly: provider.isViewerMode,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText:
                    'Amount (₹) for ${CurrencyFormatter.formatMonthYear(widget.month)}',
                prefixText: '₹ ',
                border: const OutlineInputBorder(),
                suffixIcon: provider.isViewerMode
                    ? null
                    : IconButton(
                        tooltip: 'Reset to default rate',
                        icon: const Icon(Icons.refresh),
                        onPressed: () {
                          _amountCtrl.text = activeRate.toStringAsFixed(0);
                        },
                      ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Payment Mode',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['UPI', 'Cash', 'Bank Transfer', 'Cheque'].map((mode) {
                final selected = _paidVia == mode;
                return ChoiceChip(
                  label: Text(mode),
                  selected: selected,
                  selectedColor: const Color(0xFFE0E7FF),
                  onSelected: provider.isViewerMode
                      ? null
                      : (_) => setState(() => _paidVia = mode),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: provider.isViewerMode
                  ? null
                  : () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _paidDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _paidDate = picked);
                    },
              child: InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today, size: 17),
                  suffixIcon: Icon(Icons.arrow_drop_down),
                ),
                child: Text(
                  'Date Paid: ${CurrencyFormatter.formatDate(_paidDate)}',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _ContactReadOnlyTile(
              role: 'Owner',
              name: latestFlat.ownerName,
              phone: provider.shouldHidePhones ? '' : latestFlat.ownerPhone,
            ),
            if (isTenant) ...[
              const SizedBox(height: 8),
              _ContactReadOnlyTile(
                role: 'Resident (Tenant)',
                name: latestFlat.residentName,
                phone: provider.shouldHidePhones ? '' : latestFlat.phone,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              readOnly: provider.isViewerMode,
              decoration: const InputDecoration(
                labelText: 'Remarks / Transaction Reference (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: provider.isViewerMode
                  ? FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    )
                  : FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _isPaid
                      ? const Color(0xFF15803D)
                      : const Color(0xFFDC2626),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final amt =
                      double.tryParse(_amountCtrl.text.trim()) ?? activeRate;
                  widget.onSave(
                    amt,
                    _isPaid,
                    _paidVia,
                    _notesCtrl.text.trim(),
                    _paidDate,
                  );
                  Navigator.pop(context);
                },
                icon: Icon(
                  _isPaid ? Icons.check_circle : Icons.pending_actions,
                  size: 18,
                ),
                label: Text(
                  _isPaid ? 'Save as PAID' : 'Save as PENDING',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactReadOnlyTile extends StatelessWidget {
  final String role;
  final String name;
  final String phone;

  const _ContactReadOnlyTile({
    required this.role,
    required this.name,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = name.isNotEmpty ? name : 'Not set';
    final displayPhone = phone.isNotEmpty ? phone : 'No phone number';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline, size: 19, color: Color(0xFF1E3A8A)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$role: $displayName',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  displayPhone,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: phone.isNotEmpty
                        ? Colors.grey.shade800
                        : Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          if (phone.isNotEmpty)
            IconButton(
              tooltip: 'Call $role',
              icon: const Icon(Icons.call, color: Color(0xFF16A34A)),
              onPressed: () => PhoneHelper.callNumber(context, phone),
            ),
        ],
      ),
    );
  }
}
