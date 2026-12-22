import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/main.dart';
import 'package:spendwise/models/transaction_model.dart';
import 'package:spendwise/providers/transaction_provider.dart';
import 'package:spendwise/services/notification_service.dart';
import 'package:spendwise/services/transaction_service.dart';
import 'package:spendwise/utils/app_constants.dart';
import 'package:spendwise/widgets/balance_card.dart';
import 'package:spendwise/widgets/category_item.dart';
import 'package:spendwise/widgets/custom_bottom_navbar.dart';
import 'package:spendwise/widgets/expense_chart.dart';
import 'package:spendwise/widgets/transaction_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 1 - Reusable Widgets', () {
    testWidgets('BalanceCard calculates Total Balance = Income - Expenses',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BalanceCard(
              totalIncome: 5000.00,
              totalExpenses: 1750.50,
            ),
          ),
        ),
      );

      expect(find.text('\$3,249.50'), findsOneWidget);
      expect(find.text('\$5,000.00'), findsOneWidget);
      expect(find.text('\$1,750.50'), findsOneWidget);
      expect(find.text('Healthy'), findsOneWidget);
    });

    testWidgets('TransactionCard renders income and expense formatting',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TransactionCard(
                  title: 'Monthly Salary',
                  category: AppConstants.incomeCategories.first,
                  amount: 4200.00,
                  date: DateTime(2026, 12, 1),
                  isIncome: true,
                ),
                TransactionCard(
                  title: 'Grocery Store',
                  category: AppConstants.expenseCategories.first,
                  amount: 85.40,
                  date: DateTime(2026, 12, 2),
                  isIncome: false,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Monthly Salary'), findsOneWidget);
      expect(find.text('+\$4,200.00'), findsOneWidget);
      expect(find.text('Grocery Store'), findsOneWidget);
      expect(find.text('-\$85.40'), findsOneWidget);
    });

    testWidgets('CategoryItem responds to taps', (WidgetTester tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CategoryItem(
              category: AppConstants.expenseCategories.first,
              isSelected: false,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Food'));
      expect(tapped, isTrue);
    });

    testWidgets('ExpenseChart displays empty state when no entries provided',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ExpenseChart(entries: []),
          ),
        ),
      );

      expect(find.text('No expense data available yet.'), findsOneWidget);
    });

    testWidgets('CustomBottomNavbar triggers tab and add callbacks',
        (WidgetTester tester) async {
      int selectedTab = 0;
      bool addPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: CustomBottomNavbar(
              currentIndex: selectedTab,
              onTabSelected: (index) => selectedTab = index,
              onAddPressed: () => addPressed = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Statistics'));
      expect(selectedTab, 2);

      await tester.tap(find.byIcon(Icons.add_rounded));
      expect(addPressed, isTrue);
    });
  });

  group('Phase 2 - UI and Navigation', () {
    testWidgets('LoginScreen validates and navigates to Register and Home',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const SpendWiseApp(initialRoute: AppConstants.routeLogin),
      );

      expect(find.text('Welcome Back'), findsOneWidget);

      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Join SpendWise'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue with Local Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Statistics'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('HomeScreen navigates across tabs, Add Transaction, and Budget',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const SpendWiseApp(initialRoute: AppConstants.routeMain),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();
      expect(find.text('No transactions found'), findsOneWidget);

      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();
      expect(find.text('This Month'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Monthly Budgets'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Add Transaction'), findsOneWidget);
    });
  });

  group('Phase 3 - Transaction Management & Persistence', () {
    test('Add, update, delete, and persist transactions locally', () async {
      final provider = TransactionProvider();
      await provider.initialize();

      final addedIncome = await provider.addTransaction(
        title: 'Monthly Salary',
        amount: 3500.00,
        type: TransactionType.income,
        categoryId: 'inc_salary',
        date: DateTime(2026, 12, 1),
      );
      final addedExpense = await provider.addTransaction(
        title: 'Supermarket',
        amount: 250.50,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 5),
        description: 'Weekly groceries',
      );

      expect(addedIncome, isTrue);
      expect(addedExpense, isTrue);
      expect(provider.transactions.length, 2);
      expect(provider.totalIncome, 3500.00);
      expect(provider.totalExpenses, 250.50);
      expect(provider.totalBalance, 3249.50);

      // Reload a fresh provider instance to verify local persistence
      final reloaded = TransactionProvider();
      await reloaded.initialize();
      expect(reloaded.transactions.length, 2);
      expect(reloaded.totalBalance, 3249.50);

      // Edit transaction
      final expense = reloaded.transactions.firstWhere((t) => t.isExpense);
      await reloaded.updateTransaction(expense.copyWith(amount: 300.00));
      expect(reloaded.totalExpenses, 300.00);
      expect(reloaded.totalBalance, 3200.00);

      // Delete transaction
      await reloaded.deleteTransaction(expense.id);
      expect(reloaded.transactions.length, 1);
      expect(reloaded.totalExpenses, 0.0);
      expect(reloaded.totalBalance, 3500.00);
    });
  });

  group('Phase 4 - Monthly & Category Budget Management', () {
    test('Calculates overall and category budget progress accurately', () async {
      final provider = TransactionProvider();
      await provider.initialize();
      final dec2026 = DateTime(2026, 12, 1);

      await provider.saveBudget(month: dec2026, limitAmount: 1000.00);
      await provider.saveBudget(
        month: dec2026,
        limitAmount: 300.00,
        categoryId: 'exp_food',
      );

      await provider.addTransaction(
        title: 'Groceries',
        amount: 250.00,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 10),
      );
      await provider.addTransaction(
        title: 'Rent',
        amount: 600.00,
        type: TransactionType.expense,
        categoryId: 'exp_bills',
        date: DateTime(2026, 12, 12),
      );

      final overall = provider.getOverallBudgetProgress(dec2026);
      expect(overall, isNotNull);
      expect(overall!.spent, 850.00);
      expect(overall.remaining, 150.00);
      expect(overall.percentage, 85);
      expect(overall.isWarning, isTrue);
      expect(overall.isExceeded, isFalse);

      final catList = provider.getCategoryBudgetProgressList(dec2026);
      expect(catList.length, 1);
      expect(catList.first.spent, 250.00);
      expect(catList.first.remaining, 50.00);
      expect(catList.first.isWarning, isTrue);

      // Exceed food budget
      await provider.addTransaction(
        title: 'Dinner Out',
        amount: 80.00,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 15),
      );

      final updatedCat = provider.getCategoryBudgetProgressList(dec2026).first;
      expect(updatedCat.spent, 330.00);
      expect(updatedCat.remaining, -30.00);
      expect(updatedCat.isExceeded, isTrue);

      // Verify local persistence & delete
      final reloaded = TransactionProvider();
      await reloaded.initialize();
      expect(reloaded.budgets.length, 2);
      await reloaded.deleteBudget(updatedCat.budget.id);
      expect(reloaded.budgets.length, 1);
    });
  });

  group('Phase 5 - Statistics & Period Filtering', () {
    test('Filters transactions by period and computes category rankings',
        () async {
      final provider = TransactionProvider();
      await provider.initialize();
      final refDate = DateTime(2026, 12, 22);

      await provider.addTransaction(
        title: 'Dec Salary',
        amount: 4000,
        type: TransactionType.income,
        categoryId: 'inc_salary',
        date: DateTime(2026, 12, 1),
      );
      await provider.addTransaction(
        title: 'Dec Groceries',
        amount: 450,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 21),
      );
      await provider.addTransaction(
        title: 'Dec Electricity',
        amount: 150,
        type: TransactionType.expense,
        categoryId: 'exp_bills',
        date: DateTime(2026, 12, 10),
      );
      await provider.addTransaction(
        title: 'Nov Flight',
        amount: 800,
        type: TransactionType.expense,
        categoryId: 'exp_transportation',
        date: DateTime(2026, 11, 15),
      );

      expect(
        provider.getIncomeForPeriod(StatsPeriod.thisMonth, referenceDate: refDate),
        4000,
      );
      expect(
        provider.getExpensesForPeriod(StatsPeriod.thisMonth, referenceDate: refDate),
        600,
      );
      expect(
        provider.getExpensesForPeriod(StatsPeriod.lastMonth, referenceDate: refDate),
        800,
      );
      expect(
        provider.getExpensesForPeriod(StatsPeriod.thisYear, referenceDate: refDate),
        1400,
      );

      final ranked = provider.getExpenseDistribution(
        period: StatsPeriod.thisMonth,
        referenceDate: refDate,
      );
      expect(ranked.length, 2);
      expect(ranked.first.category.name, 'Food');
      expect(ranked.first.amount, 450);

      final monthlySeries = provider.getMonthlyExpenseSeries(
        monthCount: 6,
        referenceDate: refDate,
      );
      expect(monthlySeries.length, 6);
      expect(monthlySeries.last.value, 600);
      expect(monthlySeries[4].value, 800);
    });
  });

  group('Phase 6 - Spending Alerts & Deduplication', () {
    test('Triggers 80% warning and 100% exceeded alerts without duplicates',
        () async {
      final provider = TransactionProvider();
      await provider.initialize();
      final dec2026 = DateTime(2026, 12, 1);

      await provider.saveBudget(month: dec2026, limitAmount: 1000.00);
      await provider.saveBudget(
        month: dec2026,
        limitAmount: 200.00,
        categoryId: 'exp_food',
      );

      // Reach 80% of monthly budget (800 / 1000)
      await provider.addTransaction(
        title: 'Rent',
        amount: 800.00,
        type: TransactionType.expense,
        categoryId: 'exp_bills',
        date: DateTime(2026, 12, 5),
      );

      final firstAlerts = provider.consumeLastTriggeredAlerts();
      expect(firstAlerts.length, 1);
      expect(firstAlerts.first.severity, AlertSeverity.warning);

      // Adding another small expense staying under 100% should NOT duplicate the 80% warning
      await provider.addTransaction(
        title: 'Coffee',
        amount: 50.00,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 6),
      );
      expect(provider.consumeLastTriggeredAlerts(), isEmpty);

      // Exceed both overall monthly budget (1050 / 1000) and Food budget (250 / 200)
      await provider.addTransaction(
        title: 'Big Grocery Run',
        amount: 200.00,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 7),
      );
      final exceededAlerts = provider.consumeLastTriggeredAlerts();
      expect(exceededAlerts.length, 2);
      expect(
        exceededAlerts.every((a) => a.severity == AlertSeverity.exceeded),
        isTrue,
      );

      // Another expense should NOT duplicate the exceeded alerts
      await provider.addTransaction(
        title: 'Snack',
        amount: 10.00,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: DateTime(2026, 12, 8),
      );
      expect(provider.consumeLastTriggeredAlerts(), isEmpty);
    });
  });

  group('Phase 7 - End-to-End UI Flows', () {
    testWidgets('Add transaction via UI updates Home, Transactions, and Statistics',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const SpendWiseApp(initialRoute: AppConstants.routeMain),
      );
      await tester.pumpAndSettle();

      // Open Add Transaction screen from central + button
      await tester.tap(find.byIcon(Icons.add_rounded).last);
      await tester.pumpAndSettle();

      // Enter expense amount & title
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount'),
        '125.00',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Weekly Groceries',
      );

      // Scroll to Save button and tap
      await tester.scrollUntilVisible(
        find.text('Save Transaction'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Transaction'));
      await tester.pumpAndSettle();

      // Verify HomeScreen shows updated expense & recent transaction
      expect(find.text('-\$125.00'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Weekly Groceries'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Weekly Groceries'), findsOneWidget);

      // Switch to Transactions tab and verify item appears
      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();
      expect(find.text('Weekly Groceries'), findsWidgets);

      // Switch to Statistics tab and verify charts render without error
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();
      expect(find.text('Income vs. Expenses'), findsOneWidget);
      await tester.drag(find.text('Income vs. Expenses'), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('Expense Distribution by Category'), findsOneWidget);
    });

    testWidgets('BudgetScreen and Alerts sheet open cleanly from Home',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const SpendWiseApp(initialRoute: AppConstants.routeMain),
      );
      await tester.pumpAndSettle();

      // Open Alerts sheet
      await tester.tap(find.byTooltip('Spending Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('Spending Alerts'), findsOneWidget);
      expect(find.text('No spending alerts right now'), findsOneWidget);

      // Close sheet
      Navigator.of(tester.element(find.text('Spending Alerts'))).pop();
      await tester.pumpAndSettle();

      // Open BudgetScreen
      await tester.tap(find.byTooltip('Monthly Budget'));
      await tester.pumpAndSettle();
      expect(find.text('Overall Monthly Budget'), findsOneWidget);
      expect(find.text('Category Budgets'), findsOneWidget);
    });
  });
}
