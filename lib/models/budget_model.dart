import '../utils/app_constants.dart';
import 'category_model.dart';

/// Monthly budget model (overall when [categoryId] is null, or category-specific).
class BudgetModel {
  final String id;
  final String monthKey; // Format: YYYY-MM
  final double limitAmount;
  final String? categoryId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BudgetModel({
    required this.id,
    required this.monthKey,
    required this.limitAmount,
    this.categoryId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isOverall => categoryId == null;

  CategoryModel? get category =>
      categoryId == null ? null : AppConstants.getCategoryById(categoryId!);

  String get displayName =>
      isOverall ? 'Monthly Budget' : (category?.name ?? 'Category Budget');

  BudgetModel copyWith({
    String? id,
    String? monthKey,
    double? limitAmount,
    String? categoryId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      monthKey: monthKey ?? this.monthKey,
      limitAmount: limitAmount ?? this.limitAmount,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'monthKey': monthKey,
      'limitAmount': limitAmount,
      'categoryId': categoryId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now();
    return BudgetModel(
      id: map['id'] as String,
      monthKey: map['monthKey'] as String,
      limitAmount: (map['limitAmount'] as num).toDouble(),
      categoryId: map['categoryId'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : now,
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : now,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Computed spending progress for a given [BudgetModel].
class BudgetProgress {
  final BudgetModel budget;
  final double spent;

  const BudgetProgress({
    required this.budget,
    required this.spent,
  });

  double get remaining => budget.limitAmount - spent;

  double get usageRatio =>
      budget.limitAmount <= 0 ? 0.0 : spent / budget.limitAmount;

  double get clampedRatio => usageRatio.clamp(0.0, 1.0);

  int get percentage => (usageRatio * 100).round();

  bool get isExceeded => usageRatio >= AppConstants.budgetExceededThreshold;

  bool get isWarning =>
      !isExceeded && usageRatio >= AppConstants.budgetWarningThreshold;
}
