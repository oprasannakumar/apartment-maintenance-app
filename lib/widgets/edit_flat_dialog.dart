import 'package:flutter/material.dart';
import '../models/flat_model.dart';
import '../utils/phone_helper.dart';

class EditFlatDialog extends StatefulWidget {
  final FlatModel flat;
  final void Function(FlatModel updated) onSave;

  const EditFlatDialog({super.key, required this.flat, required this.onSave});

  @override
  State<EditFlatDialog> createState() => _EditFlatDialogState();
}

class _EditFlatDialogState extends State<EditFlatDialog> {
  late bool _isOccupied;
  late String _occupiedBy;
  late TextEditingController _flatNumberCtrl;
  late TextEditingController _blockCtrl;
  late TextEditingController _floorLabelCtrl;
  late TextEditingController _ownerCtrl;
  late TextEditingController _ownerPhoneCtrl;
  late TextEditingController _residentCtrl;
  late TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _isOccupied = widget.flat.isOccupied;
    _occupiedBy = widget.flat.occupiedBy;
    _flatNumberCtrl = TextEditingController(text: widget.flat.flatNumber);
    _blockCtrl = TextEditingController(text: widget.flat.block);
    _floorLabelCtrl = TextEditingController(text: widget.flat.floorLabel);
    _ownerCtrl = TextEditingController(text: widget.flat.ownerName);
    _ownerPhoneCtrl = TextEditingController(text: widget.flat.ownerPhone);
    _residentCtrl = TextEditingController(text: widget.flat.residentName);
    _phoneCtrl = TextEditingController(text: widget.flat.phone);
  }

  @override
  void dispose() {
    _flatNumberCtrl.dispose();
    _blockCtrl.dispose();
    _floorLabelCtrl.dispose();
    _ownerCtrl.dispose();
    _ownerPhoneCtrl.dispose();
    _residentCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTenant = _isOccupied && _occupiedBy == 'tenant';

    return AlertDialog(
      title: Text('Edit Flat ${widget.flat.displayLabel}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _flatNumberCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Flat No.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _floorLabelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Floor Label',
                      hintText: 'GF, FF, 1...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _blockCtrl,
              decoration: const InputDecoration(
                labelText: 'Block / Tower (Optional)',
                hintText: 'e.g. Block A',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Occupied Flat'),
              value: _isOccupied,
              onChanged: (v) => setState(() => _isOccupied = v),
            ),
            if (_isOccupied) ...[
              const Text(
                'Occupied By',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Owner')),
                      selected: _occupiedBy == 'owner',
                      selectedColor: const Color(0xFFE0E7FF),
                      onSelected: (_) => setState(() => _occupiedBy = 'owner'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Tenant')),
                      selected: _occupiedBy == 'tenant',
                      selectedColor: const Color(0xFFE0E7FF),
                      onSelected: (_) => setState(() => _occupiedBy = 'tenant'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _ownerCtrl,
              decoration: const InputDecoration(
                labelText: 'Owner Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _ownerPhoneCtrl,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Owner Phone Number',
                prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                suffixIcon: _ownerPhoneCtrl.text.trim().isNotEmpty
                    ? IconButton(
                        tooltip: 'Call Owner',
                        icon: const Icon(Icons.call, color: Color(0xFF16A34A)),
                        onPressed: () => PhoneHelper.callNumber(
                          context,
                          _ownerPhoneCtrl.text.trim(),
                        ),
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            if (isTenant) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _residentCtrl,
                decoration: const InputDecoration(
                  labelText: 'Resident (Tenant) Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Resident Phone Number',
                  prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                  suffixIcon: _phoneCtrl.text.trim().isNotEmpty
                      ? IconButton(
                          tooltip: 'Call Resident',
                          icon: const Icon(
                            Icons.call,
                            color: Color(0xFF16A34A),
                          ),
                          onPressed: () => PhoneHelper.callNumber(
                            context,
                            _phoneCtrl.text.trim(),
                          ),
                        )
                      : null,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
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
          onPressed: () {
            final nextFlatNum = _flatNumberCtrl.text.trim();
            widget.onSave(
              widget.flat.copyWith(
                flatNumber:
                    nextFlatNum.isEmpty ? widget.flat.flatNumber : nextFlatNum,
                block: _blockCtrl.text.trim(),
                floorLabel: _floorLabelCtrl.text.trim(),
                isOccupied: _isOccupied,
                occupiedBy: _occupiedBy,
                ownerName: _ownerCtrl.text.trim(),
                ownerPhone: _ownerPhoneCtrl.text.trim(),
                residentName: _residentCtrl.text.trim(),
                phone: _phoneCtrl.text.trim(),
              ),
            );
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
