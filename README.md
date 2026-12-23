# SpendWise – Personal Expense Tracker

A modern, clean, local-first personal finance mobile application built with **Flutter** and **Dart**.

## Features

- **Home Dashboard**: Real-time Total Balance (`Total Income - Total Expenses`), Income & Expense summary, Current Monthly Budget progress, Spending Overview donut chart, Spending Alerts bell, and Recent Transactions.
- **Income & Expense Management**: Add, edit, and delete transactions with form validation, predefined categories (with icons and colors), date picker, optional notes, search, and type filtering.
- **Monthly & Category Budgets**: Set overall monthly spending limits and category-specific budgets, switch months, monitor usage via progress bars, and view visual warnings at 80% and 100%+.
- **Charts & Statistics (`fl_chart`)**: Income vs. Expenses bar chart, Expense Distribution by category donut chart, 6-month Monthly Spending Trends line chart, Financial Summary (Net Cash Flow & Savings Rate), and Most Expensive Categories — filterable by **This Week**, **This Month**, **Last Month**, and **This Year**.
- **In-App Spending Alerts**: Local threshold alerts at 80% warning and 100% exceeded for overall and category budgets, with persistent deduplication per budget/month/threshold.
- **Firebase Authentication**: Email/password registration and sign-in, with a local guest option.
- **Cloud Firestore**: Signed-in users' transactions and budgets are stored under their Firebase user ID. Guest data remains local on the device.
- **Firestore Security Rules**: Users can access only their own transaction and budget documents (`firestore.rules`).
- **Local Persistence**: Guest data and spending-alert deduplication are persisted via `SharedPreferences` behind `LocalStorageService`.

## Project Structure

```text
lib/
  main.dart
  models/
    budget_model.dart
    category_model.dart
    transaction_model.dart
  providers/
    transaction_provider.dart
  screens/
    add_transaction_screen.dart
    budget_screen.dart
    home_screen.dart
    login_screen.dart
    profile_screen.dart
    register_screen.dart
    splash_screen.dart
    statistics_screen.dart
    transactions_screen.dart
  services/
    budget_service.dart
    local_storage_service.dart
    notification_service.dart
    transaction_service.dart
  utils/
    app_colors.dart
    app_constants.dart
    app_theme.dart
  widgets/
    balance_card.dart
    category_item.dart
    custom_bottom_navbar.dart
    expense_chart.dart
    transaction_card.dart
```

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
