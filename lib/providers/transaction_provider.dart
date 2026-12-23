import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';
import '../services/budget_service.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';
import '../services/transaction_service.dart';
import '../utils/app_constants.dart';
import '../widgets/expense_chart.dart';

/// Central application state provider for finance data and the active profile.
class TransactionProvider extends ChangeNotifier {
  final TransactionService _transactionService;
  final BudgetService _budgetService;
  final NotificationService _notificationService;
  final LocalStorageService _storageService;

  TransactionProvider({
    TransactionService? transactionService,
    BudgetService? budgetService,
    NotificationService? notificationService,
    LocalStorageService? storageService,
  })  : _storageService = storageService ?? LocalStorageService(),
        _transactionService = transactionService ??
            TransactionService(storage: storageService ?? LocalStorageService()),
        _budgetService = budgetService ??
            BudgetService(storage: storageService ?? LocalStorageService()),
        _notificationService = notificationService ??
            NotificationService(
              storage: storageService ?? LocalStorageService(),
              budgetService: budgetService ??
                  BudgetService(
                    storage: storageService ?? LocalStorageService(),
                  ),
            );

  List<TransactionModel> _transactions = [];
  List<BudgetModel> _budgets = [];
  final List<SpendingAlert> _alerts = [];
  List<SpendingAlert> _lastTriggeredAlerts = [];
  LocalUserSession _userSession = LocalUserSession.empty;
  DateTime _selectedBudgetMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );
  bool _isLoading = false;
  bool _initialized = false;
  String? _errorMessage;
  int _idCounter = 0;

  String _generateId(String prefix) {
    _idCounter += 1;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  List<SpendingAlert> get alerts => List.unmodifiable(_alerts);
  List<SpendingAlert> get lastTriggeredAlerts =>
      List.unmodifiable(_lastTriggeredAlerts);
  int get unreadAlertCount => _alerts.where((a) => !a.isRead).length;
  LocalUserSession get userSession => _userSession;
  DateTime get selectedBudgetMonth => _selectedBudgetMonth;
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
    if (Firebase.apps.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await loadAuthenticatedUser(user);
        return;
      }
    }
    await loadAll();
  }

  /// Loads only the signed-in user's cloud data.
  Future<void> loadAuthenticatedUser(User user) async {
    _isLoading = true;
    _errorMessage = null;
    _transactionService.userId = user.uid;
    _budgetService.userId = user.uid;
    _userSession = LocalUserSession(
      name: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'SpendWise User'),
      email: user.email ?? '',
      isLoggedIn: true,
      isCloudUser: true,
    );
    notifyListeners();
    try {
      _transactions = await _transactionService.getAllTransactions();
      _budgets = await _budgetService.getAllBudgets();
      _initialized = true;
      await _evaluateAlertsForMonth(DateTime.now());
    } catch (_) {
      _errorMessage = 'Could not load your cloud data. Please try again.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _transactions = await _transactionService.getAllTransactions();
      _budgets = await _budgetService.getAllBudgets();
      _userSession = await _storageService.readUserSession();
      _initialized = true;
      await _evaluateAlertsForMonth(DateTime.now());
    } catch (_) {
      _errorMessage = 'Failed to load local financial data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Transaction Operations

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
      _lastTriggeredAlerts = [];
      final now = DateTime.now();
      final transaction = TransactionModel(
        id: _generateId('tx'),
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
      if (transaction.isExpense) {
        await _evaluateAlertsForMonth(date);
      }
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
      _lastTriggeredAlerts = [];
      final timestamped = updated.copyWith(updatedAt: DateTime.now());
      _transactions = await _transactionService.updateTransaction(timestamped);
      if (timestamped.isExpense) {
        await _evaluateAlertsForMonth(timestamped.date);
      }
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

  // Budget Operations

  void setSelectedBudgetMonth(DateTime month) {
    _selectedBudgetMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  Future<bool> saveBudget({
    String? id,
    required DateTime month,
    required double limitAmount,
    String? categoryId,
  }) async {
    try {
      _errorMessage = null;
      _lastTriggeredAlerts = [];
      final now = DateTime.now();
      final monthKey = AppConstants.getMonthKey(month);
      final budget = BudgetModel(
        id: id ?? _generateId('bdg'),
        monthKey: monthKey,
        limitAmount: limitAmount,
        categoryId: categoryId,
        createdAt: now,
        updatedAt: now,
      );
      _budgets = await _budgetService.saveBudget(budget);
      await _notificationService.resetAlertsForBudget(
        monthKey: monthKey,
        categoryId: categoryId,
      );
      await _evaluateAlertsForMonth(month);
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not save budget.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBudget(String id) async {
    try {
      _errorMessage = null;
      BudgetModel? target;
      for (final b in _budgets) {
        if (b.id == id) {
          target = b;
          break;
        }
      }
      _budgets = await _budgetService.deleteBudget(id);
      if (target != null) {
        await _notificationService.resetAlertsForBudget(
          monthKey: target.monthKey,
          categoryId: target.categoryId,
        );
      }
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not delete budget.';
      notifyListeners();
      return false;
    }
  }

  BudgetProgress? getOverallBudgetProgress([DateTime? month]) {
    return _budgetService.getOverallBudgetProgress(
      budgets: _budgets,
      transactions: _transactions,
      month: month ?? _selectedBudgetMonth,
    );
  }

  List<BudgetProgress> getCategoryBudgetProgressList([DateTime? month]) {
    return _budgetService.getCategoryBudgetProgressList(
      budgets: _budgets,
      transactions: _transactions,
      month: month ?? _selectedBudgetMonth,
    );
  }

  // Spending Alert Operations

  Future<void> _evaluateAlertsForMonth(DateTime month) async {
    final newAlerts = await _notificationService.evaluateSpendingAlerts(
      budgets: _budgets,
      transactions: _transactions,
      month: month,
    );
    if (newAlerts.isNotEmpty) {
      _alerts.insertAll(0, newAlerts);
      _lastTriggeredAlerts = newAlerts;
    }
  }

  List<SpendingAlert> consumeLastTriggeredAlerts() {
    final copy = List<SpendingAlert>.from(_lastTriggeredAlerts);
    _lastTriggeredAlerts = [];
    return copy;
  }

  void markAllAlertsRead() {
    for (int i = 0; i < _alerts.length; i++) {
      _alerts[i] = _alerts[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  void clearAlerts() {
    _alerts.clear();
    notifyListeners();
  }

  // Filtering & Statistics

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

  // Local Session Operations

  Future<void> saveUserSession(LocalUserSession session) async {
    _transactionService.userId = null;
    _budgetService.userId = null;
    await _storageService.saveUserSession(session);
    _userSession = session;
    notifyListeners();
  }

  Future<void> clearUserSession() async {
    await _storageService.clearUserSession();
    _userSession = LocalUserSession.empty;
    _transactionService.userId = null;
    _budgetService.userId = null;
    _transactions = [];
    _budgets = [];
    _alerts.clear();
    _initialized = false;
    notifyListeners();
  }
}
