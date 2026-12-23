import '../models/transaction_model.dart';
import '../utils/app_constants.dart';
import '../widgets/expense_chart.dart';
import 'local_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Time period filter options for financial statistics.
enum StatsPeriod {
  thisWeek,
  thisMonth,
  lastMonth,
  thisYear;

  String get label {
    switch (this) {
      case StatsPeriod.thisWeek:
        return 'This Week';
      case StatsPeriod.thisMonth:
        return 'This Month';
      case StatsPeriod.lastMonth:
        return 'Last Month';
      case StatsPeriod.thisYear:
        return 'This Year';
    }
  }
}

/// Handles transaction persistence and financial calculations.
class TransactionService {
  final LocalStorageService _storage;
  String? userId;

  TransactionService({LocalStorageService? storage})
      : _storage = storage ?? LocalStorageService();

  Future<List<TransactionModel>> getAllTransactions() async {
    final uid = userId;
    if (uid != null) {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .get();
      final transactions = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data()))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return transactions;
    }
    final rawList =
        await _storage.readJsonList(AppConstants.transactionsStorageKey);
    final transactions = rawList
        .map(TransactionModel.fromMap)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return transactions;
  }

  Future<List<TransactionModel>> addTransaction(
    TransactionModel transaction,
  ) async {
    final uid = userId;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .doc(transaction.id)
          .set(transaction.toMap());
      return getAllTransactions();
    }
    final current = await getAllTransactions();
    current.add(transaction);
    current.sort((a, b) => b.date.compareTo(a.date));
    await _persist(current);
    return current;
  }

  Future<List<TransactionModel>> updateTransaction(
    TransactionModel updated,
  ) async {
    final uid = userId;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .doc(updated.id)
          .set(updated.toMap());
      return getAllTransactions();
    }
    final current = await getAllTransactions();
    final index = current.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      current[index] = updated;
      current.sort((a, b) => b.date.compareTo(a.date));
      await _persist(current);
    }
    return current;
  }

  Future<List<TransactionModel>> deleteTransaction(String id) async {
    final uid = userId;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .doc(id)
          .delete();
      return getAllTransactions();
    }
    final current = await getAllTransactions();
    current.removeWhere((t) => t.id == id);
    await _persist(current);
    return current;
  }

  Future<void> clearAllTransactions() async {
    final uid = userId;
    if (uid != null) {
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions');
      final snapshot = await collection.get();
      for (final document in snapshot.docs) {
        await document.reference.delete();
      }
      return;
    }
    await _storage.removeKey(AppConstants.transactionsStorageKey);
  }

  Future<void> _persist(List<TransactionModel> transactions) async {
    await _storage.writeJsonList(
      AppConstants.transactionsStorageKey,
      transactions.map((t) => t.toMap()).toList(),
    );
  }

  // Pure Financial Calculations

  double calculateTotalIncome(List<TransactionModel> transactions) {
    return transactions
        .where((t) => t.isIncome)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  double calculateTotalExpenses(List<TransactionModel> transactions) {
    return transactions
        .where((t) => t.isExpense)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  double calculateBalance(List<TransactionModel> transactions) {
    return calculateTotalIncome(transactions) -
        calculateTotalExpenses(transactions);
  }

  List<TransactionModel> filterByMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    return transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList();
  }

  List<TransactionModel> filterByPeriod(
    List<TransactionModel> transactions,
    StatsPeriod period, {
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (period) {
      case StatsPeriod.thisWeek:
        final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 7));
        return transactions.where((t) {
          final d = DateTime(t.date.year, t.date.month, t.date.day);
          return !d.isBefore(startOfWeek) && d.isBefore(endOfWeek);
        }).toList();

      case StatsPeriod.thisMonth:
        return transactions
            .where((t) => t.date.year == now.year && t.date.month == now.month)
            .toList();

      case StatsPeriod.lastMonth:
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        return transactions
            .where((t) =>
                t.date.year == lastMonth.year &&
                t.date.month == lastMonth.month)
            .toList();

      case StatsPeriod.thisYear:
        return transactions.where((t) => t.date.year == now.year).toList();
    }
  }

  List<CategoryChartEntry> getExpenseDistribution(
    List<TransactionModel> transactions,
  ) {
    final Map<String, double> totals = {};
    for (final tx in transactions) {
      if (!tx.isExpense) continue;
      totals[tx.categoryId] = (totals[tx.categoryId] ?? 0) + tx.amount;
    }

    final entries = totals.entries.map((entry) {
      return CategoryChartEntry(
        category: AppConstants.getCategoryById(entry.key),
        amount: entry.value,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    return entries;
  }

  /// Returns monthly expense totals for the last [monthCount] months (oldest -> newest).
  List<MapEntry<DateTime, double>> getMonthlyExpenseSeries(
    List<TransactionModel> transactions, {
    int monthCount = 6,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final List<MapEntry<DateTime, double>> series = [];

    for (int i = monthCount - 1; i >= 0; i--) {
      final target = DateTime(now.year, now.month - i, 1);
      final total = transactions
          .where((t) =>
              t.isExpense &&
              t.date.year == target.year &&
              t.date.month == target.month)
          .fold<double>(0.0, (sum, t) => sum + t.amount);
      series.add(MapEntry(target, total));
    }

    return series;
  }
}
