import 'package:flutter/foundation.dart';

import '../models/transaction_model.dart';
import '../services/local_storage_service.dart';
import '../services/transaction_service.dart';
import '../widgets/expense_chart.dart';

/// Central application state provider for transactions and local user session.
class TransactionProvider extends ChangeNotifier {
  final TransactionService _transactionService;
  final LocalStorageService _storageService;

  TransactionProvider({
    TransactionService? transactionService,
    LocalStorageService? storageService,
  })  : _storageService = storageService ?? LocalStorageService(),
        _transactionService = transactionService ??
            TransactionService(storage: storageService ?? LocalStorageService());

  List<TransactionModel> _transactions = [];
  LocalUserSession _userSession = LocalUserSession.empty;
  bool _isLoading = false;
  bool _initialized = false;
  String? _errorMessage;

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  LocalUserSession get userSession => _userSession;
  bool get isLoading => _isLoading;
  bool get initialized => _initialized;
  String? get errorMessage => _errorMessage;

  double get totalIncome =>
      _transactionService.calculateTotalIncome(_transactions);

  double get totalExpenses =>
      _transactionService.calculateTotalExpenses(_transactions);

  double get totalBalance =>
      _transactionService.calculateBalance(_transactions);

  List<TransactionModel> get recentTransactions =>
      _transactions.take(5).toList(growable: false);

  Future<void> initialize() async {
    if (_initialized) return;
    await loadAll();
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _transactions = await _transactionService.getAllTransactions();
      _userSession = await _storageService.readUserSession();
      _initialized = true;
    } catch (e) {
      _errorMessage = 'Failed to load local financial data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    String? description,
  }) async {
    try {
      _errorMessage = null;
      final now = DateTime.now();
      final transaction = TransactionModel(
        id: 'tx_${now.microsecondsSinceEpoch}',
        title: title.trim(),
        amount: amount,
        type: type,
        categoryId: categoryId,
        date: date,
        description:
            description?.trim().isEmpty ?? true ? null : description!.trim(),
        createdAt: now,
        updatedAt: now,
      );
      _transactions = await _transactionService.addTransaction(transaction);
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not save transaction.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTransaction(TransactionModel updated) async {
    try {
      _errorMessage = null;
      final timestamped = updated.copyWith(updatedAt: DateTime.now());
      _transactions = await _transactionService.updateTransaction(timestamped);
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not update transaction.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTransaction(String id) async {
    try {
      _errorMessage = null;
      _transactions = await _transactionService.deleteTransaction(id);
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not delete transaction.';
      notifyListeners();
      return false;
    }
  }

  List<TransactionModel> getFilteredTransactions({
    String query = '',
    TransactionType? typeFilter,
  }) {
    final normalized = query.trim().toLowerCase();
    return _transactions.where((tx) {
      if (typeFilter != null && tx.type != typeFilter) return false;
      if (normalized.isEmpty) return true;
      final inTitle = tx.title.toLowerCase().contains(normalized);
      final inCategory = tx.category.name.toLowerCase().contains(normalized);
      final inDesc =
          (tx.description ?? '').toLowerCase().contains(normalized);
      return inTitle || inCategory || inDesc;
    }).toList();
  }

  List<TransactionModel> getTransactionsForPeriod(
    StatsPeriod period, {
    DateTime? referenceDate,
  }) {
    return _transactionService.filterByPeriod(
      _transactions,
      period,
      referenceDate: referenceDate,
    );
  }

  List<CategoryChartEntry> getExpenseDistribution({
    StatsPeriod? period,
    DateTime? referenceDate,
  }) {
    final source = period == null
        ? _transactions
        : getTransactionsForPeriod(period, referenceDate: referenceDate);
    return _transactionService.getExpenseDistribution(source);
  }

  List<MapEntry<DateTime, double>> getMonthlyExpenseSeries({
    int monthCount = 6,
    DateTime? referenceDate,
  }) {
    return _transactionService.getMonthlyExpenseSeries(
      _transactions,
      monthCount: monthCount,
      referenceDate: referenceDate,
    );
  }

  double getIncomeForPeriod(StatsPeriod period, {DateTime? referenceDate}) {
    return _transactionService.calculateTotalIncome(
      getTransactionsForPeriod(period, referenceDate: referenceDate),
    );
  }

  double getExpensesForPeriod(StatsPeriod period, {DateTime? referenceDate}) {
    return _transactionService.calculateTotalExpenses(
      getTransactionsForPeriod(period, referenceDate: referenceDate),
    );
  }

  Future<void> saveUserSession(LocalUserSession session) async {
    await _storageService.saveUserSession(session);
    _userSession = session;
    notifyListeners();
  }

  Future<void> clearUserSession() async {
    await _storageService.clearUserSession();
    _userSession = LocalUserSession.empty;
    notifyListeners();
  }
}
