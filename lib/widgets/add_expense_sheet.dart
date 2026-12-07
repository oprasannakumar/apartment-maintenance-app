import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense_model.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';

class AddExpenseSheet extends StatefulWidget {
  final ExpenseModel? existing;
  final void Function(ExpenseModel expense) onSave;

  const AddExpenseSheet({super.key, this.existing, required this.onSave});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _paidToCtrl;
  late TextEditingController _notesCtrl;
  late ExpenseCategory _category;
  late DateTime _date;
  late String _paidVia;
  String? _exigencyFundId;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _amountCtrl = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.amount.toStringAsFixed(0)
          : '',
    );
    _paidToCtrl = TextEditingController(text: widget.existing?.paidTo ?? '');
    _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
    _category = widget.existing?.category ?? ExpenseCategory.watchmanSalary;
    _date = widget.existing?.date ?? DateTime.now();
    _paidVia = widget.existing?.paidVia ?? 'UPI';
    _exigencyFundId = widget.existing?.exigencyFundId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _paidToCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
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
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long,
                      color: Color(0xFFDC2626),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isEdit ? 'Update Expense Log' : 'Add New Expense Log',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Expense Category',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ExpenseCategory.values.map((c) {
                  final selected = c == _category;
                  return ChoiceChip(
                    avatar: Icon(
                      c.icon,
                      size: 16,
                      color: selected ? Colors.white : c.color,
                    ),
                    label: Text(
                      c.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : Colors.black87,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: const Color(0xFF1E40AF),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFF1E40AF)
                          : Colors.grey.shade300,
                    ),
                    onSelected: (_) => setState(() => _category = c),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount Spent (₹) *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) return 'Enter valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title / Purpose *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setState(() => _date = picked);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today, size: 17),
                        ),
                        child: Text(
                          CurrencyFormatter.formatDate(_date),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownMenu<String>(
                      initialSelection: _paidVia,
                      expandedInsets: EdgeInsets.zero,
                      label: const Text('Paid Via'),
                      menuStyle: MenuStyle(
                        backgroundColor:
                            const WidgetStatePropertyAll(Colors.white),
                        elevation: const WidgetStatePropertyAll(4),
                        shape: WidgetStatePropertyAll(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      dropdownMenuEntries: const [
                        DropdownMenuEntry(value: 'UPI', label: 'UPI'),
                        DropdownMenuEntry(value: 'Cash', label: 'Cash'),
                        DropdownMenuEntry(
                          value: 'Bank Transfer',
                          label: 'Bank Transfer',
                        ),
                        DropdownMenuEntry(value: 'Cheque', label: 'Cheque'),
                      ],
                      onSelected: (v) {
                        if (v != null) setState(() => _paidVia = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _paidToCtrl,
                decoration: const InputDecoration(
                  labelText: 'Paid To / Vendor Name',
                  prefixIcon: Icon(Icons.person_pin_circle_outlined, size: 19),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bill / Voucher / Notes (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              Builder(
                builder: (context) {
                  final funds = context.read<ApartmentProvider>().exigencyFunds;
                  if (funds.isEmpty) return const SizedBox.shrink();
                  final validValue = funds.any((f) => f.id == _exigencyFundId)
                      ? _exigencyFundId
                      : null;
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: DropdownMenu<String?>(
                      initialSelection: validValue,
                      expandedInsets: EdgeInsets.zero,
                      label: const Text('Link to Exigency Fund (Optional)'),
                      leadingIcon: const Icon(Icons.campaign_outlined, size: 19),
                      menuStyle: MenuStyle(
                        backgroundColor:
                            const WidgetStatePropertyAll(Colors.white),
                        elevation: const WidgetStatePropertyAll(4),
                        shape: WidgetStatePropertyAll(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      dropdownMenuEntries: [
                        const DropdownMenuEntry<String?>(
                          value: null,
                          label: 'None (Regular Maintenance)',
                        ),
                        ...funds.map(
                          (f) => DropdownMenuEntry<String?>(
                            value: f.id,
                            label: f.title,
                          ),
                        ),
                      ],
                      onSelected: (v) => setState(() => _exigencyFundId = v),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    final expense = ExpenseModel(
                      id: widget.existing?.id ??
                          DateTime.now().millisecondsSinceEpoch.toString(),
                      title: _titleCtrl.text.trim(),
                      category: _category,
                      amount: double.parse(_amountCtrl.text.trim()),
                      date: _date,
                      paidTo: _paidToCtrl.text.trim(),
                      paidVia: _paidVia,
                      notes: _notesCtrl.text.trim(),
                      exigencyFundId: _exigencyFundId,
                    );
                    widget.onSave(expense);
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(
                    isEdit ? 'Update Expense' : 'Log Expense',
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
      ),
    );
  }
}
