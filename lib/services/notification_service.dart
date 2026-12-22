import '../models/budget_model.dart';
import '../models/transaction_model.dart';
import '../utils/app_constants.dart';
import 'budget_service.dart';
import 'local_storage_service.dart';

/// Severity level for an in-app spending alert.
enum AlertSeverity { warning, exceeded }

/// Represents a local in-app spending alert triggered by budget thresholds.
class SpendingAlert {
  final String key;
  final String title;
  final String message;
  final AlertSeverity severity;
  final DateTime createdAt;
  final bool isRead;

  const SpendingAlert({
    required this.key,
    required this.title,
    required this.message,
    required this.severity,
    required this.createdAt,
    this.isRead = false,
  });

  SpendingAlert copyWith({bool? isRead}) {
    return SpendingAlert(
      key: key,
      title: title,
      message: message,
      severity: severity,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Manages local in-app spending alerts and deduplicates threshold notifications.
class NotificationService {
  final LocalStorageService _storage;
  final BudgetService _budgetService;

  NotificationService({
    LocalStorageService? storage,
    BudgetService? budgetService,
  })  : _storage = storage ?? LocalStorageService(),
        _budgetService = budgetService ??
            BudgetService(storage: storage ?? LocalStorageService());

  /// Evaluates all budgets for [month] against actual [transactions] and returns
  /// only newly crossed alerts (deduplicated per budget, month, and threshold).
  Future<List<SpendingAlert>> evaluateSpendingAlerts({
    required List<BudgetModel> budgets,
    required List<TransactionModel> transactions,
    required DateTime month,
  }) async {
    final triggeredKeys =
        await _storage.readStringSet(AppConstants.triggeredAlertsStorageKey);
    final List<SpendingAlert> newAlerts = [];
    final now = DateTime.now();

    final overallProgress = _budgetService.getOverallBudgetProgress(
      budgets: budgets,
      transactions: transactions,
      month: month,
    );
    if (overallProgress != null) {
      _checkProgress(
        progress: overallProgress,
        triggeredKeys: triggeredKeys,
        newAlerts: newAlerts,
        now: now,
      );
    }

    final categoryProgressList = _budgetService.getCategoryBudgetProgressList(
      budgets: budgets,
      transactions: transactions,
      month: month,
    );
    for (final progress in categoryProgressList) {
      _checkProgress(
        progress: progress,
        triggeredKeys: triggeredKeys,
        newAlerts: newAlerts,
        now: now,
      );
    }

    if (newAlerts.isNotEmpty) {
      await _storage.writeStringSet(
        AppConstants.triggeredAlertsStorageKey,
        triggeredKeys,
      );
    }

    return newAlerts;
  }

  void _checkProgress({
    required BudgetProgress progress,
    required Set<String> triggeredKeys,
    required List<SpendingAlert> newAlerts,
    required DateTime now,
  }) {
    final scope = progress.budget.categoryId ?? 'overall';
    final monthKey = progress.budget.monthKey;
    final label = progress.budget.displayName;

    if (progress.isExceeded) {
      final exceededKey = '$scope:$monthKey:100';
      if (!triggeredKeys.contains(exceededKey)) {
        triggeredKeys.add(exceededKey);
        // Also mark 80% as seen so warning doesn't fire after exceeded
        triggeredKeys.add('$scope:$monthKey:80');
        newAlerts.add(
          SpendingAlert(
            key: exceededKey,
            title: '$label Exceeded',
            message:
                'You have spent ${AppConstants.formatCurrency(progress.spent)} of your ${AppConstants.formatCurrency(progress.budget.limitAmount)} $label (${progress.percentage}%).',
            severity: AlertSeverity.exceeded,
            createdAt: now,
          ),
        );
      }
    } else if (progress.isWarning) {
      final warningKey = '$scope:$monthKey:80';
      if (!triggeredKeys.contains(warningKey)) {
        triggeredKeys.add(warningKey);
        newAlerts.add(
          SpendingAlert(
            key: warningKey,
            title: 'Approaching $label',
            message:
                'You have reached ${progress.percentage}% of your $label (${AppConstants.formatCurrency(progress.spent)} of ${AppConstants.formatCurrency(progress.budget.limitAmount)}).',
            severity: AlertSeverity.warning,
            createdAt: now,
          ),
        );
      }
    }
  }

  /// Resets stored threshold keys for a specific budget (e.g., when edited or deleted).
  Future<void> resetAlertsForBudget({
    required String monthKey,
    String? categoryId,
  }) async {
    final scope = categoryId ?? 'overall';
    final triggeredKeys =
        await _storage.readStringSet(AppConstants.triggeredAlertsStorageKey);
    final updated = triggeredKeys
        .where((key) => !key.startsWith('$scope:$monthKey:'))
        .toSet();
    await _storage.writeStringSet(
      AppConstants.triggeredAlertsStorageKey,
      updated,
    );
  }

  Future<void> clearTriggeredAlertKeys() async {
    await _storage.removeKey(AppConstants.triggeredAlertsStorageKey);
  }
}
