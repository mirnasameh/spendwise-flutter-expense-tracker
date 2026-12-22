import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../providers/transaction_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';

/// Monthly and Category-Specific Budget Management screen.
class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  Future<void> _openBudgetDialog(
    BuildContext context, {
    required DateTime month,
    BudgetModel? existing,
    bool forceCategory = false,
  }) async {
    final amountController = TextEditingController(
      text: existing != null ? existing.limitAmount.toStringAsFixed(2) : '',
    );
    final formKey = GlobalKey<FormState>();
    bool isCategoryBudget =
        existing != null ? !existing.isOverall : forceCategory;
    CategoryModel selectedCategory = existing?.category ??
        AppConstants.expenseCategories.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.paddingLG,
                AppConstants.paddingLG,
                AppConstants.paddingLG,
                MediaQuery.of(context).viewInsets.bottom +
                    AppConstants.paddingLG,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          existing != null
                              ? 'Edit ${existing.displayName}'
                              : (isCategoryBudget
                                  ? 'Set Category Budget'
                                  : 'Set Monthly Budget'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    Text(
                      AppConstants.formatMonthYear(month),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    if (existing == null && !forceCategory) ...[
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Overall'),
                            icon: Icon(Icons.account_balance_wallet_outlined),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('Category'),
                            icon: Icon(Icons.category_outlined),
                          ),
                        ],
                        selected: {isCategoryBudget},
                        onSelectionChanged: (selection) {
                          setModalState(() {
                            isCategoryBudget = selection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (isCategoryBudget && existing == null) ...[
                      DropdownButtonFormField<CategoryModel>(
                        initialValue: selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Expense Category',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: AppConstants.expenseCategories.map((cat) {
                          return DropdownMenuItem<CategoryModel>(
                            value: cat,
                            child: Row(
                              children: [
                                Icon(cat.icon, color: cat.color, size: 18),
                                const SizedBox(width: 10),
                                Text(cat.name),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setModalState(() => selectedCategory = value);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Budget Limit',
                        hintText: 'e.g. 1500.00',
                        prefixIcon: Icon(Icons.attach_money_rounded),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Please enter a budget limit';
                        final parsed = double.tryParse(text);
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid amount greater than 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final limit = double.parse(amountController.text.trim());
                        final saved =
                            await context.read<TransactionProvider>().saveBudget(
                                  id: existing?.id,
                                  month: month,
                                  limitAmount: limit,
                                  categoryId: isCategoryBudget
                                      ? (existing?.categoryId ??
                                          selectedCategory.id)
                                      : null,
                                );
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        if (saved) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                existing != null
                                    ? 'Budget updated.'
                                    : 'Budget saved.',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(
                        existing != null ? 'Update Budget' : 'Save Budget',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteBudget(
    BuildContext context,
    BudgetModel budget,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Budget'),
        content: Text(
          'Remove the ${budget.displayName} limit of ${AppConstants.formatCurrency(budget.limitAmount)}?',
        ),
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
    await context.read<TransactionProvider>().deleteBudget(budget.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Budget deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        final selectedMonth = provider.selectedBudgetMonth;
        final overallProgress =
            provider.getOverallBudgetProgress(selectedMonth);
        final categoryProgressList =
            provider.getCategoryBudgetProgressList(selectedMonth);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Monthly Budget'),
            actions: [
              IconButton(
                tooltip: 'Add Budget',
                onPressed: () => _openBudgetDialog(
                  context,
                  month: selectedMonth,
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppConstants.paddingMD),
            children: [
              // Month Switcher
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Previous Month',
                        onPressed: () => provider.setSelectedBudgetMonth(
                          DateTime(
                            selectedMonth.year,
                            selectedMonth.month - 1,
                          ),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        AppConstants.formatMonthYear(selectedMonth),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      IconButton(
                        tooltip: 'Next Month',
                        onPressed: () => provider.setSelectedBudgetMonth(
                          DateTime(
                            selectedMonth.year,
                            selectedMonth.month + 1,
                          ),
                        ),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Overall Monthly Budget Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Overall Monthly Budget',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (overallProgress == null)
                    TextButton.icon(
                      onPressed: () => _openBudgetDialog(
                        context,
                        month: selectedMonth,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Set Limit'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (overallProgress == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingLG),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.savings_outlined,
                          size: 40,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No overall budget for ${AppConstants.formatMonthYear(selectedMonth)}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Set a monthly target to monitor spending and receive alerts before overspending.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _openBudgetDialog(
                            context,
                            month: selectedMonth,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Set Monthly Budget'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                _BudgetProgressCard(
                  progress: overallProgress,
                  onEdit: () => _openBudgetDialog(
                    context,
                    month: selectedMonth,
                    existing: overallProgress.budget,
                  ),
                  onDelete: () =>
                      _confirmDeleteBudget(context, overallProgress.budget),
                ),

              const SizedBox(height: 24),

              // Category Budgets Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Category Budgets',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  TextButton.icon(
                    onPressed: () => _openBudgetDialog(
                      context,
                      month: selectedMonth,
                      forceCategory: true,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Category'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (categoryProgressList.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.category_outlined,
                          size: 36,
                          color: AppColors.muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No category budgets yet',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Create limits for Food, Shopping, Bills, and other categories.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Column(
                  children: categoryProgressList.map((progress) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BudgetProgressCard(
                        progress: progress,
                        onEdit: () => _openBudgetDialog(
                          context,
                          month: selectedMonth,
                          existing: progress.budget,
                        ),
                        onDelete: () =>
                            _confirmDeleteBudget(context, progress.budget),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _BudgetProgressCard extends StatelessWidget {
  final BudgetProgress progress;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetProgressCard({
    required this.progress,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final category = progress.budget.category;
    final barColor = progress.isExceeded
        ? AppColors.expense
        : (progress.isWarning ? AppColors.warning : AppColors.secondary);
    final statusLabel = progress.isExceeded
        ? 'Exceeded'
        : (progress.isWarning ? 'Near Limit' : 'On Track');
    final statusBg = progress.isExceeded
        ? AppColors.expenseLight
        : (progress.isWarning ? AppColors.warningLight : AppColors.incomeLight);
    final statusFg = progress.isExceeded
        ? AppColors.expense
        : (progress.isWarning ? AppColors.warning : AppColors.income);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: (category?.color ?? AppColors.primary)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    category?.icon ?? Icons.account_balance_wallet_rounded,
                    color: category?.color ?? AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress.budget.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${progress.percentage}% used',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusFg,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'edit') onEdit();
                    if (action == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.clampedRatio,
                minHeight: 10,
                backgroundColor: AppColors.divider,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _BudgetStat(
                  label: 'Spent',
                  value: AppConstants.formatCurrency(progress.spent),
                  valueColor: AppColors.textPrimary,
                ),
                _BudgetStat(
                  label: progress.remaining < 0 ? 'Over by' : 'Remaining',
                  value: AppConstants.formatCurrency(progress.remaining.abs()),
                  valueColor: progress.remaining < 0
                      ? AppColors.expense
                      : AppColors.income,
                ),
                _BudgetStat(
                  label: 'Limit',
                  value:
                      AppConstants.formatCurrency(progress.budget.limitAmount),
                  valueColor: AppColors.textSecondary,
                  alignEnd: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool alignEnd;

  const _BudgetStat({
    required this.label,
    required this.value,
    required this.valueColor,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
