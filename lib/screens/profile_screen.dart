import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../services/firebase_auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';

/// Profile and Settings screen with account controls and quick navigation.
class ProfileScreen extends StatelessWidget {
  final VoidCallback? onOpenBudgets;

  const ProfileScreen({
    super.key,
    this.onOpenBudgets,
  });

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Sign out of your SpendWise account? Your cloud data will remain in your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final transactionProvider = context.read<TransactionProvider>();
    await FirebaseAuthService().signOut();
    await transactionProvider.clearUserSession();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppConstants.routeLogin,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final session = provider.userSession;
    final displayName =
        session.name.isNotEmpty ? session.name : 'SpendWise User';
    final displayEmail =
        session.email.isNotEmpty ? session.email : 'local@spendwise.app';
    final initials = displayName
        .trim()
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.paddingMD),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.paddingLG),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      initials.isEmpty ? 'SW' : initials,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          displayEmail,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.incomeLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            session.isCloudUser
                                ? 'Cloud Account Active'
                                : 'Local Guest Profile',
                            style: TextStyle(
                              color: AppColors.income,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Finance Tools',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: _ProfileIconBox(
                    icon: Icons.pie_chart_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Monthly Budgets',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Set overall and category spending limits'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenBudgets ??
                      () => Navigator.of(context)
                          .pushNamed(AppConstants.routeBudget),
                ),
                const Divider(indent: 64),
                ListTile(
                  leading: const _ProfileIconBox(
                    icon: Icons.notifications_active_outlined,
                    color: AppColors.warning,
                  ),
                  title: const Text(
                    'Spending Alerts',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    provider.alerts.isEmpty
                        ? 'Active for 80% warning & 100% budget limits'
                        : '${provider.alerts.length} alert(s) triggered this session',
                  ),
                  trailing: provider.unreadAlertCount > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.expenseLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${provider.unreadAlertCount} new',
                            style: const TextStyle(
                              color: AppColors.expense,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : null,
                ),
                const Divider(indent: 64),
                ListTile(
                  leading: _ProfileIconBox(
                    icon: Icons.info_outline_rounded,
                    color: AppColors.secondary,
                  ),
                  title: const Text(
                    'About SpendWise',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Version ${AppConstants.appVersion} • Local Mode',
                  ),
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: AppConstants.appName,
                      applicationVersion: AppConstants.appVersion,
                      applicationLegalese:
                          'Personal Expense Tracker running in local storage mode.',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _confirmSignOut(context),
            icon: const Icon(Icons.logout_rounded, color: AppColors.expense),
            label: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.expense),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.expenseLight, width: 1.5),
              backgroundColor: AppColors.expenseLight.withValues(alpha: 0.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _ProfileIconBox({
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
