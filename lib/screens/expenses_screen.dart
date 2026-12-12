import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense_model.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/add_expense_sheet.dart';
import '../widgets/expense_tile_widget.dart';
import '../widgets/month_picker_dialog.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  ExpenseCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final allMonthExpenses = provider.getExpensesForSelectedMonth();
    final filteredExpenses = _selectedCategory == null
        ? allMonthExpenses
        : allMonthExpenses
            .where((e) => e.category == _selectedCategory)
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Expense Logs',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Clear Filter',
            icon: Icon(
              _selectedCategory == null
                  ? Icons.filter_alt
                  : Icons.filter_alt_off,
            ),
            onPressed: () => setState(() => _selectedCategory = null),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
        children: [
          Row(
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
                    CurrencyFormatter.formatMonthYear(provider.selectedMonth),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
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
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Expenses (${CurrencyFormatter.formatMonthYear(provider.selectedMonth)})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(provider.monthlyExpensesTotal),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.receipt_long,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _selectedCategory == null,
                  selectedColor: const Color(0xFFE0E7FF),
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                for (final cat in ExpenseCategory.values) ...[
                  FilterChip(
                    label: Text(cat.label),
                    selected: _selectedCategory == cat,
                    selectedColor: const Color(0xFFE0E7FF),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filteredExpenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  'No expenses logged for ${CurrencyFormatter.formatMonthYear(provider.selectedMonth)}.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            )
          else
            for (final expense in filteredExpenses)
              ExpenseTileWidget(
                expense: expense,
                onEdit: provider.isViewerMode
                    ? null
                    : () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => AddExpenseSheet(
                            existing: expense,
                            onSave: provider.updateExpense,
                          ),
                        );
                      },
                onDelete: provider.isViewerMode
                    ? null
                    : () => provider.deleteExpense(expense.id),
              ),
        ],
      ),
      floatingActionButton: provider.isViewerMode
          ? null
          : FloatingActionButton.extended(
        backgroundColor: const Color(0xFFDC2626),
        foregroundColor: Colors.white,
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => AddExpenseSheet(onSave: provider.addExpense),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Expense Log'),
      ),
    );
  }
}
