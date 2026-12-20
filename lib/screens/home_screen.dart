import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/expense_model.dart';
import '../providers/apartment_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/add_expense_sheet.dart';
import '../widgets/balance_card.dart';
import '../widgets/edit_balance_dialog.dart';
import '../widgets/expense_tile_widget.dart';
import '../widgets/month_picker_dialog.dart';
import 'exigency_screen.dart';
import 'expenses_screen.dart';
import 'floors_maintenance_screen.dart';
import 'important_contacts_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      _DashboardTab(
        onNavigateTab: (idx) => setState(() => _currentIndex = idx),
      ),
      const FloorsMaintenanceScreen(),
      const ExpensesScreen(),
      const ExigencyScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.apartment_outlined),
              selectedIcon: Icon(Icons.apartment),
              label: 'Maintenance',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Expenses',
            ),
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Exigency',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final void Function(int tabIndex) onNavigateTab;

  const _DashboardTab({required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final settings = provider.settings;
    final totalCollectedAllTime = provider.totalMaintenanceCollectedAllTime +
        provider.totalExigencyCollectedAllTime;
    final monthExpenses = provider.getExpensesForSelectedMonth();
    final recentExpenses = monthExpenses.take(4).toList();
    final activeExigency = provider.exigencyFunds.isNotEmpty
        ? provider.exigencyFunds.first
        : null;
    final monthKey = CurrencyFormatter.monthKey(provider.selectedMonth);
    final occupiedCount =
        provider.flats.where((f) => f.isOccupiedForMonth(monthKey)).length;
    final vacantCount = provider.flats.length - occupiedCount;
    final collectionPct = provider.flats.isEmpty
        ? 0.0
        : (provider.monthlyPaidCount / provider.flats.length).clamp(0.0, 1.0);

    // Group expenses by category for selected month
    final Map<ExpenseCategory, double> categoryTotals = {};
    for (final e in monthExpenses) {
      categoryTotals[e.category] = (categoryTotals[e.category] ?? 0) + e.amount;
    }
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final isViewer = provider.isViewerMode;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Top Society Header + Month Pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.apartmentName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${settings.blocks.isNotEmpty ? '${settings.blocks.length} Blocks • ' : ''}${settings.totalFloors} Floors • ${settings.flatsPerFloor} Flats/Row (${provider.flats.length} Units)',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          final m = provider.selectedMonth;
                          provider.setSelectedMonth(
                            DateTime(m.year, m.month - 1),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.chevron_left,
                            size: 18,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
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
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            CurrencyFormatter.formatShortMonthYear(
                              provider.selectedMonth,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: provider.isCurrentMonth
                            ? null
                            : () {
                                final m = provider.selectedMonth;
                                provider.setSelectedMonth(
                                  DateTime(m.year, m.month + 1),
                                );
                              },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: provider.isCurrentMonth
                                ? Colors.grey.shade300
                                : const Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Society Current Balance Card
            BalanceCard(
              apartmentName: settings.apartmentName,
              currentBalance: provider.currentBalance,
              openingBalance: settings.openingBalance,
              totalCollected: totalCollectedAllTime,
              totalExpenses: provider.totalExpensesAllTime,
              onEditOpeningBalance: isViewer
                  ? null
                  : () {
                      showDialog(
                        context: context,
                        builder: (_) => EditBalanceDialog(
                          initialBalance: settings.openingBalance,
                          onSave: provider.updateOpeningBalance,
                        ),
                      );
                    },
              onRecordPayment: isViewer ? null : () => onNavigateTab(1),
              onAddExpense: isViewer
                  ? null
                  : () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) =>
                            AddExpenseSheet(onSave: provider.addExpense),
                      );
                    },
            ),

            // Active Exigency Fund Banner
            if (activeExigency != null) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: () => onNavigateTab(3),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.campaign,
                          color: Color(0xFFD97706),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ACTIVE EXIGENCY FUND (${CurrencyFormatter.format(activeExigency.amountPerFlat)}/flat)',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB45309),
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activeExigency.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Collected: ${CurrencyFormatter.format(activeExigency.collectedAmount)} / ${CurrencyFormatter.format(activeExigency.totalTarget)} (${activeExigency.paidCount}/${activeExigency.totalFlats} paid)',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: Color(0xFFB45309),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),

            // Month Collections Summary Card
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${CurrencyFormatter.formatMonthYear(provider.selectedMonth)} Collections',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        InkWell(
                          onTap: () => onNavigateTab(1),
                          child: const Text(
                            'View Full Grid >',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _CollectionCol(
                          label: 'Collected',
                          value: CurrencyFormatter.format(
                            provider.monthlyCollectedMaintenance,
                          ),
                          sub: '${provider.monthlyPaidCount} Paid',
                          color: const Color(0xFF16A34A),
                        ),
                        _CollectionCol(
                          label: 'Pending',
                          value: CurrencyFormatter.format(
                            provider.monthlyPendingMaintenance,
                          ),
                          sub:
                              '${provider.flats.length - provider.monthlyPaidCount} Pending',
                          color: const Color(0xFFDC2626),
                        ),
                        _CollectionCol(
                          label: 'Month Total',
                          value: CurrencyFormatter.format(
                            provider.monthlyExpectedMaintenance,
                          ),
                          sub: '${provider.flats.length} Flats',
                          color: const Color(0xFF1E3A8A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Collection Progress & Occupancy Card
            Card(
              elevation: 0,
              color: Colors.white,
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Collection & Occupancy Overview',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Share.share(provider.buildMaintenanceReport());
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.share_outlined,
                                  size: 14,
                                  color: Color(0xFF1E3A8A),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Share Report',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: collectionPct,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF16A34A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(collectionPct * 100).round()}% collected (${provider.monthlyPaidCount} of ${provider.flats.length} flats paid)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Occupied Flats',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF1E40AF),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$occupiedCount Flats • ${CurrencyFormatter.format(settings.occupiedRate)}/mo',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Vacant Flats',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF7E22CE),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$vacantCount Flats • ${CurrencyFormatter.format(settings.vacantRate)}/mo',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF6B21A8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Monthly Expense Breakdown by Category
            if (sortedCategories.isNotEmpty) ...[
              const SizedBox(height: 14),
              Card(
                elevation: 0,
                color: Colors.white,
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Expense Breakdown',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(
                              provider.monthlyExpensesTotal,
                            ),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final entry in sortedCategories.take(4)) ...[
                        Builder(
                          builder: (context) {
                            final total = provider.monthlyExpensesTotal;
                            final ratio = total <= 0
                                ? 0.0
                                : (entry.value / total).clamp(0.0, 1.0);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            entry.key.icon,
                                            size: 14,
                                            color: entry.key.color,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            entry.key.label,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${CurrencyFormatter.format(entry.value)} (${(ratio * 100).round()}%)',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 5,
                                      backgroundColor: Colors.grey.shade100,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        entry.key.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Recent Expense Logs
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recent Expense Logs',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Watchman salary, lift, generator bills etc.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                if (!isViewer)
                  TextButton.icon(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) =>
                            AddExpenseSheet(onSave: provider.addExpense),
                      );
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text(
                      'Add Log',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (recentExpenses.isEmpty)
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No expenses logged for ${CurrencyFormatter.formatMonthYear(provider.selectedMonth)}.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                ),
              )
            else
              for (final expense in recentExpenses)
                ExpenseTileWidget(
                  expense: expense,
                  onEdit: isViewer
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
                  onDelete:
                      isViewer ? null : () => provider.deleteExpense(expense.id),
                ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => onNavigateTab(2),
                child: const Text(
                  'View All Expense Records',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.contact_phone_outlined,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                title: const Text(
                  'Important Contacts',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Electrician, Plumber, Lift Maintenance (${provider.contacts.length} saved)',
                  style: const TextStyle(fontSize: 12),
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
          ],
        ),
      ),
    );
  }
}

class _CollectionCol extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;

  const _CollectionCol({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
