import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/category_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';

/// Data point for rendering a category slice in [ExpenseChart].
class CategoryChartEntry {
  final CategoryModel category;
  final double amount;

  const CategoryChartEntry({
    required this.category,
    required this.amount,
  });
}

/// Reusable donut chart displaying expense distribution by category.
class ExpenseChart extends StatefulWidget {
  final List<CategoryChartEntry> entries;
  final double height;
  final bool showLegend;
  final String emptyMessage;

  const ExpenseChart({
    super.key,
    required this.entries,
    this.height = 200,
    this.showLegend = true,
    this.emptyMessage = 'No expense data available yet.',
  });

  @override
  State<ExpenseChart> createState() => _ExpenseChartState();
}

class _ExpenseChartState extends State<ExpenseChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final validEntries =
        widget.entries.where((e) => e.amount > 0).toList(growable: false);
    final total = validEntries.fold<double>(0, (sum, e) => sum + e.amount);

    if (validEntries.isEmpty || total <= 0) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLG),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.pie_chart_outline_rounded,
                color: AppColors.muted,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.emptyMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (event, pieTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          _touchedIndex = -1;
                          return;
                        }
                        _touchedIndex = pieTouchResponse
                            .touchedSection!.touchedSectionIndex;
                      });
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  sectionsSpace: 2,
                  centerSpaceRadius: widget.height * 0.28,
                  sections: List.generate(validEntries.length, (index) {
                    final entry = validEntries[index];
                    final isTouched = index == _touchedIndex;
                    final percentage = (entry.amount / total) * 100;

                    return PieChartSectionData(
                      color: entry.category.color,
                      value: entry.amount,
                      title: percentage >= 8
                          ? '${percentage.toStringAsFixed(0)}%'
                          : '',
                      radius: isTouched ? 42 : 34,
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.surface,
                      ),
                    );
                  }),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Total Spent',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppConstants.formatCompactCurrency(total),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.showLegend) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: validEntries.map((entry) {
              final pct = (entry.amount / total) * 100;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: entry.category.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${entry.category.name} (${pct.toStringAsFixed(0)}%)',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
