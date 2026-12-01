import 'package:flutter/material.dart';

import '../routing/app_router.dart';

typedef AdminMenuDestination = ({String route, String label, IconData icon});

class AdminMoreMenu extends StatelessWidget {
  const AdminMoreMenu({
    super.key,
    required this.currentPath,
    required this.hasSitePricing,
  });

  final String currentPath;
  final bool hasSitePricing;

  static List<AdminMenuDestination> destinations(bool hasSitePricing) => [
    (
      route: AppRoutes.designProjects,
      label: 'مشاريع التصميم',
      icon: Icons.design_services_outlined,
    ),
    if (hasSitePricing)
      (
        route: AppRoutes.siteEngineerPricingProjects,
        label: 'التسعير',
        icon: Icons.edit_note_outlined,
      ),
    (
      route: AppRoutes.archivedProjects,
      label: 'الأرشيف',
      icon: Icons.archive_outlined,
    ),
    (
      route: AppRoutes.completedProjects,
      label: 'المشاريع المكتملة',
      icon: Icons.verified_outlined,
    ),
    (
      route: AppRoutes.recentlyDeleted,
      label: 'المحذوفات',
      icon: Icons.restore_from_trash_outlined,
    ),
    (
      route: AppRoutes.financial,
      label: 'المالية',
      icon: Icons.account_balance_outlined,
    ),
    (
      route: AppRoutes.adminUsers,
      label: 'إدارة المستخدمين',
      icon: Icons.people_outlined,
    ),
    (
      route: AppRoutes.settings,
      label: 'الإعدادات',
      icon: Icons.settings_outlined,
    ),
  ];

  static bool matches(String path, String route) =>
      path == route || path.startsWith('$route/');

  @override
  Widget build(BuildContext context) {
    final options = destinations(hasSitePricing);
    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'المزيد',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final option in options)
            ListTile(
              leading: Icon(option.icon),
              title: Text(option.label),
              selected: matches(currentPath, option.route),
              onTap: () => Navigator.of(context).pop(option.route),
            ),
        ],
      ),
    );
  }
}
