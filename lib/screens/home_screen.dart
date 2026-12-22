import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../services/notification_service.dart';
import '../services/transaction_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../widgets/balance_card.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/expense_chart.dart';
import '../widgets/transaction_card.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'transactions_screen.dart';

/// Main application shell hosting the 4-tab bottom navigation and Home Dashboard.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  void _openAddTransaction([TransactionModel? existing]) {
    Navigator.of(context).pushNamed(
      AppConstants.routeAddTransaction,
      arguments: existing,
    );
  }

  void _openBudgetScreen() {
    Navigator.of(context).pushNamed(AppConstants.routeBudget);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeDashboardTab(
        onAddTransaction: () => _openAddTransaction(),
        onEditTransaction: (tx) => _openAddTransaction(tx),
        onOpenBudget: _openBudgetScreen,
        onViewAllTransactions: () => setState(() => _currentIndex = 1),
      ),
      const TransactionsScreen(),
      const StatisticsScreen(),
      ProfileScreen(onOpenBudgets: _openBudgetScreen),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: CustomBottomNavbar(
        currentIndex: _currentIndex,
        onTabSelected: (index) => setState(() => _currentIndex = index),
        onAddPressed: () => _openAddTransaction(),
      ),
    );
  }
}

class _HomeDashboardTab extends StatelessWidget {
  final VoidCallback onAddTransaction;
  final ValueChanged<TransactionModel> onEditTransaction;
  final VoidCallback onOpenBudget;
  final VoidCallback onViewAllTransactions;

  const _HomeDashboardTab({
    required this.onAddTransaction,
    required this.onEditTransaction,
    required this.onOpenBudget,
    required this.onViewAllTransactions,
  });

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TransactionModel tx,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text('Delete "${tx.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<TransactionProvider>().deleteTransaction(tx.id);
  }

  void _showAlertsSheet(BuildContext context) {
    final provider = context.read<TransactionProvider>();
    provider.markAllAlertsRead();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer<TransactionProvider>(
          builder: (context, p, _) {
            final alerts = p.alerts;
            return Padding(
              padding: const EdgeInsets.all(AppConstants.paddingLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Spending Alerts',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (alerts.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            p.clearAlerts();
                            Navigator.of(context).pop();
                          },
                          child: const Text('Clear All'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (alerts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 40,
                            color: AppColors.muted,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No spending alerts right now',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'You will be notified when spending reaches 80% or exceeds a budget.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: alerts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final alert = alerts[index];
                          final isExceeded =
                              alert.severity == AlertSeverity.exceeded;
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isExceeded
                                  ? AppColors.expenseLight
                                  : AppColors.warningLight,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isExceeded
                                      ? Icons.error_outline_rounded
                                      : Icons.warning_amber_rounded,
                                  color: isExceeded
                                      ? AppColors.expense
                                      : AppColors.warning,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alert.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: isExceeded
                                              ? AppColors.expense
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        alert.message,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        final displayName = provider.userSession.name.isNotEmpty
            ? provider.userSession.name
            : 'SpendWise User';
        final recent = provider.recentTransactions;
        final monthEntries = provider.getExpenseDistribution(
          period: StatsPeriod.thisMonth,
        );
        final currentMonthBudget =
            provider.getOverallBudgetProgress(DateTime.now());

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 68,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_greeting()},',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                ),
                Text(
                  displayName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Spending Alerts',
                onPressed: () => _showAlertsSheet(context),
                icon: Badge(
                  isLabelVisible: provider.unreadAlertCount > 0,
                  label: Text('${provider.unreadAlertCount}'),
                  backgroundColor: AppColors.expense,
                  child: const Icon(Icons.notifications_outlined),
                ),
              ),
              IconButton(
                tooltip: 'Monthly Budget',
                onPressed: onOpenBudget,
                icon: const Icon(Icons.savings_outlined),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: provider.loadAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingMD,
                AppConstants.paddingSM,
                AppConstants.paddingMD,
                AppConstants.paddingLG,
              ),
              children: [
                BalanceCard(
                  totalIncome: provider.totalIncome,
                  totalExpenses: provider.totalExpenses,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onAddTransaction,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text('Add Transaction'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenBudget,
                        icon: const Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 19,
                        ),
                        label: const Text('Monthly Budget'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _SectionHeader(
                  title: 'Current Monthly Budget',
                  actionLabel: 'Manage',
                  onAction: onOpenBudget,
                ),
                const SizedBox(height: 10),
                Card(
                  child: InkWell(
                    onTap: onOpenBudget,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLG),
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.paddingMD),
                      child: currentMonthBudget == null
                          ? const Row(
                              children: [
                                Icon(
                                  Icons.track_changes_rounded,
                                  color: AppColors.primary,
                                  size: 28,
                                ),
                                SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'No monthly budget set',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Tap to set a spending limit and monitor your progress.',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.muted,
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppConstants.formatMonthYear(
                                        DateTime.now(),
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: currentMonthBudget.isExceeded
                                            ? AppColors.expenseLight
                                            : (currentMonthBudget.isWarning
                                                ? AppColors.warningLight
                                                : AppColors.incomeLight),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${currentMonthBudget.percentage}% used',
                                        style: TextStyle(
                                          color: currentMonthBudget.isExceeded
                                              ? AppColors.expense
                                              : (currentMonthBudget.isWarning
                                                  ? AppColors.warning
                                                  : AppColors.income),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: currentMonthBudget.clampedRatio,
                                    minHeight: 9,
                                    backgroundColor: AppColors.divider,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      currentMonthBudget.isExceeded
                                          ? AppColors.expense
                                          : (currentMonthBudget.isWarning
                                              ? AppColors.warning
                                              : AppColors.secondary),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Spent: ${AppConstants.formatCurrency(currentMonthBudget.spent)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      currentMonthBudget.remaining < 0
                                          ? 'Over by ${AppConstants.formatCurrency(currentMonthBudget.remaining.abs())}'
                                          : 'Left: ${AppConstants.formatCurrency(currentMonthBudget.remaining)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: currentMonthBudget.remaining < 0
                                            ? AppColors.expense
                                            : AppColors.income,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const _SectionHeader(title: 'Spending Overview'),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingMD),
                    child: ExpenseChart(
                      entries: monthEntries,
                      height: 185,
                      emptyMessage:
                          'Add expenses this month to see your spending breakdown.',
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _SectionHeader(
                  title: 'Recent Transactions',
                  actionLabel: 'See All',
                  onAction: onViewAllTransactions,
                ),
                const SizedBox(height: 10),
                if (recent.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 28,
                        horizontal: 16,
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 36,
                            color: AppColors.muted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No transactions yet',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap the + button to record your first income or expense.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Column(
                    children: recent.map((tx) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TransactionCard(
                          title: tx.title,
                          category: tx.category,
                          amount: tx.amount,
                          date: tx.date,
                          isIncome: tx.isIncome,
                          description: tx.description,
                          onTap: () => onEditTransaction(tx),
                          onDelete: () => _confirmDelete(context, tx),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}
