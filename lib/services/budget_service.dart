import '../models/budget_model.dart';
import '../models/transaction_model.dart';
import '../utils/app_constants.dart';
import 'local_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Handles local persistence and progress calculations for monthly and category budgets.
class BudgetService {
  final LocalStorageService _storage;
  String? userId;

  BudgetService({LocalStorageService? storage})
      : _storage = storage ?? LocalStorageService();

  Future<List<BudgetModel>> getAllBudgets() async {
    final uid = userId;
    if (uid != null) {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('budgets')
          .get();
      return snapshot.docs.map((doc) => BudgetModel.fromMap(doc.data())).toList();
    }
    final rawList = await _storage.readJsonList(AppConstants.budgetsStorageKey);
    return rawList.map(BudgetModel.fromMap).toList();
  }

  /// Creates or updates a budget. If a budget for the same [monthKey] and
  /// [categoryId] already exists, it is updated in place to avoid duplicates.
  Future<List<BudgetModel>> saveBudget(BudgetModel budget) async {
    final uid = userId;
    if (uid != null) {
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('budgets');
      final existing = (await getAllBudgets()).where(
        (item) =>
            item.monthKey == budget.monthKey &&
            item.categoryId == budget.categoryId,
      );
      final id = existing.isNotEmpty ? existing.first.id : budget.id;
      final value = budget.copyWith(id: id);
      await collection.doc(id).set(value.toMap());
      return getAllBudgets();
    }
    final current = await getAllBudgets();
    final existingIndex = current.indexWhere(
      (b) =>
          b.id == budget.id ||
          (b.monthKey == budget.monthKey && b.categoryId == budget.categoryId),
    );

    if (existingIndex != -1) {
      current[existingIndex] = budget.copyWith(
        id: current[existingIndex].id,
        createdAt: current[existingIndex].createdAt,
        updatedAt: DateTime.now(),
      );
    } else {
      current.add(budget);
    }

    await _persist(current);
    return current;
  }

  Future<List<BudgetModel>> deleteBudget(String id) async {
    final uid = userId;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('budgets')
          .doc(id)
          .delete();
      return getAllBudgets();
    }
    final current = await getAllBudgets();
    current.removeWhere((b) => b.id == id);
    await _persist(current);
    return current;
  }

  Future<void> clearAllBudgets() async {
    final uid = userId;
    if (uid != null) {
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('budgets');
      final snapshot = await collection.get();
      for (final document in snapshot.docs) {
        await document.reference.delete();
      }
      return;
    }
    await _storage.removeKey(AppConstants.budgetsStorageKey);
  }

  Future<void> _persist(List<BudgetModel> budgets) async {
    await _storage.writeJsonList(
      AppConstants.budgetsStorageKey,
      budgets.map((b) => b.toMap()).toList(),
    );
  }

  // Budget Progress Calculations

  BudgetProgress? getOverallBudgetProgress({
    required List<BudgetModel> budgets,
    required List<TransactionModel> transactions,
    required DateTime month,
  }) {
    final monthKey = AppConstants.getMonthKey(month);
    BudgetModel? overall;
    for (final b in budgets) {
      if (b.monthKey == monthKey && b.isOverall) {
        overall = b;
        break;
      }
    }
    if (overall == null) return null;

    final spent = transactions
        .where((t) => t.isExpense && t.monthKey == monthKey)
        .fold<double>(0.0, (sum, t) => sum + t.amount);

    return BudgetProgress(budget: overall, spent: spent);
  }

  List<BudgetProgress> getCategoryBudgetProgressList({
    required List<BudgetModel> budgets,
    required List<TransactionModel> transactions,
    required DateTime month,
  }) {
    final monthKey = AppConstants.getMonthKey(month);
    final categoryBudgets = budgets
        .where((b) => b.monthKey == monthKey && !b.isOverall)
        .toList();

    final progressList = categoryBudgets.map((budget) {
      final spent = transactions
          .where(
            (t) =>
                t.isExpense &&
                t.monthKey == monthKey &&
                t.categoryId == budget.categoryId,
          )
          .fold<double>(0.0, (sum, t) => sum + t.amount);
      return BudgetProgress(budget: budget, spent: spent);
    }).toList()
      ..sort((a, b) => b.usageRatio.compareTo(a.usageRatio));

    return progressList;
  }
}
