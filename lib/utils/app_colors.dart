import 'package:flutter/material.dart';

/// Centralized color palette for SpendWise – Personal Expense Tracker.
class AppColors {
  AppColors._();

  // Brand & Surface Colors
  static const Color primary = Color(0xFF172554); // Deep Navy
  static const Color primaryLight = Color(0xFF1E3A8A);
  static const Color secondary = Color(0xFF22C55E); // Soft Green
  static const Color background = Color(0xFFF8FAFC); // Light Gray
  static const Color surface = Color(0xFFFFFFFF); // White

  // Typography Colors
  static const Color textPrimary = Color(0xFF0F172A); // Dark Navy
  static const Color textSecondary = Color(0xFF64748B); // Gray

  // Semantic Financial Colors
  static const Color income = Color(0xFF16A34A); // Green
  static const Color incomeLight = Color(0xFFDCFCE7);
  static const Color expense = Color(0xFFEF4444); // Red
  static const Color expenseLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B); // Orange
  static const Color warningLight = Color(0xFFFEF3C7);

  // Neutral UI Colors
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);
  static const Color muted = Color(0xFF94A3B8);

  // Category Colors (Expense)
  static const Color catFood = Color(0xFFF97316);
  static const Color catTransport = Color(0xFF3B82F6);
  static const Color catShopping = Color(0xFFEC4899);
  static const Color catBills = Color(0xFF8B5CF6);
  static const Color catEntertainment = Color(0xFFEAB308);
  static const Color catHealthcare = Color(0xFFEF4444);
  static const Color catEducation = Color(0xFF06B6D4);
  static const Color catOtherExpense = Color(0xFF64748B);

  // Category Colors (Income)
  static const Color catSalary = Color(0xFF16A34A);
  static const Color catFreelance = Color(0xFF0EA5E9);
  static const Color catBusiness = Color(0xFF6366F1);
  static const Color catInvestments = Color(0xFF14B8A6);
  static const Color catGifts = Color(0xFFD946EF);
  static const Color catOtherIncome = Color(0xFF22C55E);
}
