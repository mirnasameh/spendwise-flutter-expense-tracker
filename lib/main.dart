import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'models/transaction_model.dart';
import 'providers/transaction_provider.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/app_constants.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SpendWiseApp());
}

class SpendWiseApp extends StatelessWidget {
  final String? initialRoute;

  const SpendWiseApp({super.key, this.initialRoute});

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppConstants.routeLogin:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );
      case AppConstants.routeRegister:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const RegisterScreen(),
        );
      case AppConstants.routeMain:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const HomeScreen(),
        );
      case AppConstants.routeAddTransaction:
        final existing = settings.arguments is TransactionModel
            ? settings.arguments as TransactionModel
            : null;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => AddTransactionScreen(existingTransaction: existing),
        );
      case AppConstants.routeBudget:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const BudgetScreen(),
        );
      case AppConstants.routeSplash:
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final startRoute = initialRoute ?? AppConstants.routeSplash;
    return ChangeNotifierProvider<TransactionProvider>(
      create: (_) => TransactionProvider()..initialize(),
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        onGenerateInitialRoutes: (String initialRouteName) => [
          _onGenerateRoute(RouteSettings(name: startRoute)),
        ],
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }
}
