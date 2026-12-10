import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rawnaq/core/routing/app_router.dart';
import 'package:rawnaq/core/widgets/admin_more_menu.dart';
import 'package:rawnaq/core/widgets/bottom_nav_bar.dart';
import 'package:rawnaq/features/auth/domain/entities/user.dart';
import 'package:rawnaq/features/auth/presentation/bloc/auth_bloc.dart';

class _NavAuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _NavAuthBloc(String role, List<String> roles)
    : super(
        AuthAuthenticated(
          user: User(
            id: 'user',
            email: 'user@example.com',
            name: 'User',
            role: role,
            roles: roles,
            isActive: true,
            createdAt: DateTime(2026),
          ),
          token: 'test',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final (role, roles, showMore, showPricing) in [
    ('admin', ['admin'], true, false),
    ('admin', ['admin', 'site_engineer'], true, true),
    ('designer', ['designer'], false, false),
  ]) {
    testWidgets('mobile More menu for $roles', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: AppRoutes.dashboard,
        routes: [
          ShellRoute(
            builder: (_, state, child) => Scaffold(
              body: child,
              bottomNavigationBar: AppBottomNavBar(
                currentPath: state.uri.toString(),
              ),
            ),
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (_, _) => const SizedBox(),
              ),
              GoRoute(
                path: AppRoutes.adminUsers,
                builder: (_, _) => const Text('Admin page'),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        BlocProvider<AuthBloc>(
          create: (_) => _NavAuthBloc(role, roles),
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      final more = find.text('المزيد');
      if (!showMore) {
        expect(more, findsNothing);
        return;
      }
      expect(more, findsOneWidget);
      expect(find.text('الصفحة الرئيسية'), findsOneWidget);
      expect(find.text('المشاريع'), findsOneWidget);
      expect(find.text('مهامي'), findsOneWidget);
      expect(find.text('جدول المهام'), findsOneWidget);

      await tester.tap(more);
      await tester.pumpAndSettle();
      final menu = find.byType(AdminMoreMenu);
      expect(menu, findsOneWidget);
      expect(find.text('التسعير'), showPricing ? findsOneWidget : findsNothing);
      final scrollable = find.descendant(
        of: menu,
        matching: find.byType(Scrollable),
      );
      for (final label in [
        'مشاريع التصميم',
        'الأرشيف',
        'المشاريع المكتملة',
        'المحذوفات',
        'المالية',
        'إدارة المستخدمين',
        'الإعدادات',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          55,
          scrollable: scrollable,
        );
        expect(find.text(label), findsOneWidget);
      }
      final users = find.text('إدارة المستخدمين');
      await tester.ensureVisible(users);
      await tester.tap(users);
      await tester.pumpAndSettle();
      expect(find.text('Admin page'), findsOneWidget);
      expect(menu, findsNothing);
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(users, 55, scrollable: scrollable);
      final selectedTile = tester.widget<ListTile>(
        find.ancestor(of: users, matching: find.byType(ListTile)),
      );
      expect(selectedTile.selected, isTrue);
    });
  }
}
