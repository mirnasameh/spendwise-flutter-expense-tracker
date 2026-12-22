import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/category_model.dart';
import 'app_colors.dart';

/// Application-wide constants, predefined categories, routes, and formatters.
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'SpendWise';
  static const String appSubtitle = 'Personal Expense Tracker';
  static const String appVersion = '1.0.0';

  // Local Storage Keys
  static const String transactionsStorageKey = 'spendwise_transactions_v1';
  static const String budgetsStorageKey = 'spendwise_budgets_v1';
  static const String userSessionStorageKey = 'spendwise_user_session_v1';
  static const String triggeredAlertsStorageKey = 'spendwise_triggered_alerts_v1';

  // Budget Thresholds
  static const double budgetWarningThreshold = 0.80;
  static const double budgetExceededThreshold = 1.00;

  // Named Routes
  static const String routeSplash = '/';
  static const String routeLogin = '/login';
  static const String routeRegister = '/register';
  static const String routeMain = '/main';
  static const String routeAddTransaction = '/add-transaction';
  static const String routeBudget = '/budget';

  // Spacing & Radius
  static const double paddingXS = 4.0;
  static const double paddingSM = 8.0;
  static const double paddingMD = 16.0;
  static const double paddingLG = 24.0;
  static const double paddingXL = 32.0;

  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 24.0;

  // Predefined Expense Categories
  static const List<CategoryModel> expenseCategories = [
    CategoryModel(
      id: 'exp_food',
      name: 'Food',
      icon: Icons.restaurant_rounded,
      color: AppColors.catFood,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_transportation',
      name: 'Transportation',
      icon: Icons.directions_car_rounded,
      color: AppColors.catTransport,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_shopping',
      name: 'Shopping',
      icon: Icons.shopping_bag_rounded,
      color: AppColors.catShopping,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_bills',
      name: 'Bills',
      icon: Icons.receipt_long_rounded,
      color: AppColors.catBills,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_entertainment',
      name: 'Entertainment',
      icon: Icons.movie_rounded,
      color: AppColors.catEntertainment,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_healthcare',
      name: 'Healthcare',
      icon: Icons.medical_services_rounded,
      color: AppColors.catHealthcare,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_education',
      name: 'Education',
      icon: Icons.school_rounded,
      color: AppColors.catEducation,
      isIncome: false,
    ),
    CategoryModel(
      id: 'exp_other',
      name: 'Other',
      icon: Icons.more_horiz_rounded,
      color: AppColors.catOtherExpense,
      isIncome: false,
    ),
  ];

  // Predefined Income Categories
  static const List<CategoryModel> incomeCategories = [
    CategoryModel(
      id: 'inc_salary',
      name: 'Salary',
      icon: Icons.account_balance_wallet_rounded,
      color: AppColors.catSalary,
      isIncome: true,
    ),
    CategoryModel(
      id: 'inc_freelance',
      name: 'Freelance',
      icon: Icons.laptop_mac_rounded,
      color: AppColors.catFreelance,
      isIncome: true,
    ),
    CategoryModel(
      id: 'inc_business',
      name: 'Business',
      icon: Icons.storefront_rounded,
      color: AppColors.catBusiness,
      isIncome: true,
    ),
    CategoryModel(
      id: 'inc_investments',
      name: 'Investments',
      icon: Icons.trending_up_rounded,
      color: AppColors.catInvestments,
      isIncome: true,
    ),
    CategoryModel(
      id: 'inc_gifts',
      name: 'Gifts',
      icon: Icons.card_giftcard_rounded,
      color: AppColors.catGifts,
      isIncome: true,
    ),
    CategoryModel(
      id: 'inc_other',
      name: 'Other',
      icon: Icons.attach_money_rounded,
      color: AppColors.catOtherIncome,
      isIncome: true,
    ),
  ];

  static List<CategoryModel> get allCategories => [
        ...expenseCategories,
        ...incomeCategories,
      ];

  static List<CategoryModel> getCategoriesByType({required bool isIncome}) {
    return isIncome ? incomeCategories : expenseCategories;
  }

  static CategoryModel getCategoryById(String id) {
    for (final category in allCategories) {
      if (category.id == id) return category;
    }
    return expenseCategories.last;
  }

  static CategoryModel getCategoryByName(String name, {required bool isIncome}) {
    final list = getCategoriesByType(isIncome: isIncome);
    for (final category in list) {
      if (category.name.toLowerCase() == name.toLowerCase()) {
        return category;
      }
    }
    return list.last;
  }

  // Formatting Helpers
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  static final NumberFormat _compactCurrencyFormatter =
      NumberFormat.compactCurrency(
    symbol: '\$',
    decimalDigits: 1,
  );

  static String formatCurrency(double amount) {
    return _currencyFormatter.format(amount);
  }

  static String formatCompactCurrency(double amount) {
    return _compactCurrencyFormatter.format(amount);
  }

  static String formatDate(DateTime date) {
    return DateFormat('MMM dd, yyyy').format(date);
  }

  static String formatShortDate(DateTime date) {
    return DateFormat('MMM dd').format(date);
  }

  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  static String getMonthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }
}
