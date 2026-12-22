import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../services/transaction_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../widgets/expense_chart.dart';

/// Financial Statistics and Charts screen powered by real local transaction data.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  StatsPeriod _selectedPeriod = StatsPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, _) {
          final periodTransactions =
              provider.getTransactionsForPeriod(_selectedPeriod);
          final periodIncome = provider.getIncomeForPeriod(_selectedPeriod);
          final periodExpenses = provider.getExpensesForPeriod(_selectedPeriod);
          final netSavings = periodIncome - periodExpenses;
          final savingsRate = periodIncome > 0
              ? ((netSavings / periodIncome) * 100).clamp(-999, 100)
              : 0.0;
          final categoryEntries = provider.getExpenseDistribution(
            period: _selectedPeriod,
          );
          final monthlySeries = provider.getMonthlyExpenseSeries(monthCount: 6);
          final hasMonthlyData = monthlySeries.any((e) => e.value > 0);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.paddingMD,
              AppConstants.paddingSM,
              AppConstants.paddingMD,
              AppConstants.paddingLG,
            ),
            children: [
              // Date Period Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: StatsPeriod.values.map((period) {
                    final selected = _selectedPeriod == period;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(period.label),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedPeriod = period),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.surface
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              if (periodTransactions.isEmpty && !hasMonthlyData)
                _EmptyStatsCard(periodLabel: _selectedPeriod.label)
              else ...[
                // Financial Summary
                Text(
                  '${_selectedPeriod.label} Summary',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryStatCard(
                        label: 'Income',
                        value: AppConstants.formatCurrency(periodIncome),
                        color: AppColors.income,
                        icon: Icons.arrow_downward_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryStatCard(
                        label: 'Expenses',
                        value: AppConstants.formatCurrency(periodExpenses),
                        color: AppColors.expense,
                        icon: Icons.arrow_upward_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingMD),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Net Cash Flow',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppConstants.formatCurrency(netSavings),
                              style: TextStyle(
                                color: netSavings >= 0
                                    ? AppColors.income
                                    : AppColors.expense,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: netSavings >= 0
                                ? AppColors.incomeLight
                                : AppColors.expenseLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Savings Rate: ${savingsRate.toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: netSavings >= 0
                                  ? AppColors.income
                                  : AppColors.expense,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Income vs. Expenses Bar Chart
                Text(
                  'Income vs. Expenses',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingMD),
                    child: (periodIncome == 0 && periodExpenses == 0)
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: Text(
                                'No income or expense activity in this period.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          )
                        : _IncomeVsExpenseBarChart(
                            income: periodIncome,
                            expenses: periodExpenses,
                          ),
                  ),
                ),

                const SizedBox(height: 22),

                // Expense Distribution by Category
                Text(
                  'Expense Distribution by Category',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingMD),
                    child: ExpenseChart(
                      entries: categoryEntries,
                      height: 200,
                      emptyMessage:
                          'No expenses recorded for ${_selectedPeriod.label.toLowerCase()}.',
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Monthly Spending & Trends Chart (Last 6 Months)
                Text(
                  'Monthly Spending Trends (Last 6 Months)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingMD),
                    child: !hasMonthlyData
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: Text(
                                'Add expenses to visualize your 6-month spending trend.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          )
                        : _MonthlySpendingTrendChart(series: monthlySeries),
                  ),
                ),

                const SizedBox(height: 22),

                // Most Expensive Categories
                Text(
                  'Most Expensive Categories',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                if (categoryEntries.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(AppConstants.paddingLG),
                      child: Center(
                        child: Text(
                          'No category spending recorded for this period.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.paddingMD),
                      child: Column(
                        children: categoryEntries.map((entry) {
                          final share = periodExpenses > 0
                              ? (entry.amount / periodExpenses)
                              : 0.0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: entry.category.color
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        entry.category.icon,
                                        color: entry.category.color,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        entry.category.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      AppConstants.formatCurrency(entry.amount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${(share * 100).toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: share.clamp(0.0, 1.0),
                                    minHeight: 7,
                                    backgroundColor: AppColors.divider,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      entry.category.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _EmptyStatsCard extends StatelessWidget {
  final String periodLabel;

  const _EmptyStatsCard({required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                size: 36,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Data for $periodLabel',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Add income and expense transactions to unlock interactive charts, category breakdowns, and spending trends.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncomeVsExpenseBarChart extends StatelessWidget {
  final double income;
  final double expenses;

  const _IncomeVsExpenseBarChart({
    required this.income,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = (income > expenses ? income : expenses);
    final maxY = maxVal <= 0 ? 100.0 : maxVal * 1.25;

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppColors.divider,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, _) => Text(
                  AppConstants.formatCompactCurrency(value),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, _) {
                  final label = value.toInt() == 0 ? 'Income' : 'Expenses';
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            BarChartGroupData(
              x: 0,
              barRods: [
                BarChartRodData(
                  toY: income,
                  color: AppColors.income,
                  width: 38,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
              ],
            ),
            BarChartGroupData(
              x: 1,
              barRods: [
                BarChartRodData(
                  toY: expenses,
                  color: AppColors.expense,
                  width: 38,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlySpendingTrendChart extends StatelessWidget {
  final List<MapEntry<DateTime, double>> series;

  const _MonthlySpendingTrendChart({required this.series});

  @override
  Widget build(BuildContext context) {
    final maxVal = series.fold<double>(
      0.0,
      (prev, item) => item.value > prev ? item.value : prev,
    );
    final maxY = maxVal <= 0 ? 100.0 : maxVal * 1.25;
    final spots = List.generate(
      series.length,
      (index) => FlSpot(index.toDouble(), series[index].value),
    );

    return SizedBox(
      height: 210,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppColors.divider,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, _) => Text(
                  AppConstants.formatCompactCurrency(value),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= series.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('MMM').format(series[idx].key),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppColors.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withValues(alpha: 0.10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
