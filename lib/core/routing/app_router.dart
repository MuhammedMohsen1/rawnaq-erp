import 'package:rawnaq/core/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/projects/presentation/pages/projects_list_page.dart';
import '../../features/projects/presentation/bloc/projects_bloc.dart';
import '../../features/projects/presentation/bloc/projects_event.dart';
import '../../features/projects/data/repositories/projects_repository_impl.dart';
import '../../features/projects/domain/enums/project_status.dart';
import '../../features/projects/domain/enums/project_type.dart';
import '../../features/gantt/presentation/pages/gantt_chart_page.dart';
import '../../features/tasks/presentation/pages/my_tasks_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/projects/presentation/pages/project_details_page.dart';
import '../../features/pricing/presentation/pages/under_pricing_page.dart';
import '../../features/execution/presentation/pages/execution_page.dart';
import '../../features/financial/presentation/pages/financial_page.dart';
import '../../features/financial/presentation/pages/project_financial_overview_page.dart';
import '../../features/admin/presentation/pages/admin_users_page.dart';
import '../../features/admin/presentation/pages/recently_deleted_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../widgets/error_page.dart';
import '../widgets/unauthorized_page.dart';
import '../layout/main_layout.dart';
import '../storage/storage_service.dart';
import '../di/injection_container.dart';
import 'custom_page_transitions.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

import '../../features/tenants/presentation/pages/tenant_control_page.dart';

class AppRoutes {
  static const String login = '/login';
  static const String resetPassword = '/reset-password';
  static const String dashboard = '/dashboard';
  static const String unauthorized = '/unauthorized';

  // Projects
  static const String projects = '/projects';
  static const String designProjects = '/projects/design';
  static const String siteEngineerPricingProjects = '/projects/site-pricing';
  static const String siteEngineerOngoingProjects = '/projects/site-engineer';
  static const String archivedProjects = '/projects/archived';
  static const String completedProjects = '/projects/completed';

  // Gantt Chart
  static const String gantt = '/gantt';

  // Tasks
  static const String tasks = '/tasks';

  // Reports
  static const String reports = '/reports';

  // Financial
  static const String financial = '/financial';
  static String projectFinancialOverview(String projectId) =>
      '/financial/projects/$projectId';

  // Settings
  static const String settings = '/settings';

  // Notifications
  static const String notifications = '/notifications';

  // Reminders
  static const String reminders = '/reminders';

  // Admin
  static const String adminUsers = '/admin/users';
  static const String subscriptions = '/admin/subscriptions';
  static const String tenantRequests = '/admin/tenant-requests';
  static const String recentlyDeleted = '/admin/recently-deleted';
  static const String recentlyDeletedLegacy = '/recently-deleted';

  // Pricing
  static String pricing(
    String projectId, {
    bool readOnly = false,
    bool hideFinancials = false,
    int? version,
  }) {
    final queryParameters = <String, String>{
      if (readOnly) 'readOnly': 'true',
      if (hideFinancials) 'hideFinancials': 'true',
      if (version != null) 'version': version.toString(),
    };
    final query = Uri(queryParameters: queryParameters).query;
    return query.isEmpty ? '/pricing/$projectId' : '/pricing/$projectId?$query';
  }

  // Execution
  static String execution(String projectId) => '/execution/$projectId';

  // Project Details
  static String projectDetails(String projectId) => '/projects/$projectId';
}

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.login,
    navigatorKey: getIt<GlobalKey<NavigatorState>>(),
    redirect: (context, state) async {
      final storageService = getIt<StorageService>();
      final token = await storageService.getToken();
      final isLoggedIn = token != null && token.isNotEmpty;

      final currentPath = state.uri.toString();
      final isOnAuthPage =
          currentPath == AppRoutes.login ||
          currentPath == AppRoutes.resetPassword;

      // If logged in and on auth page, redirect to dashboard
      if (isLoggedIn && isOnAuthPage) {
        return AppRoutes.dashboard;
      }

      // If not logged in and not on auth page, redirect to login
      if (!isLoggedIn && !isOnAuthPage) {
        return AppRoutes.login;
      }

      return null;
    },
    routes: [
      // Auth routes (no layout)
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            FadePageTransition(key: state.pageKey, child: const LoginPage()),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        pageBuilder: (context, state) => FadePageTransition(
          key: state.pageKey,
          child: const ResetPasswordPage(),
        ),
      ),

      // Unauthorized page (no layout)
      GoRoute(
        path: AppRoutes.unauthorized,
        pageBuilder: (context, state) => FadePageTransition(
          key: state.pageKey,
          child: const UnauthorizedPage(),
        ),
      ),

      // Main app shell with persistent sidebar
      ShellRoute(
        builder: (context, state, child) => MainLayout(child: child),
        routes: [
          // Dashboard
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (context, state) {
              return FadePageTransition(
                key: state.pageKey,
                child: BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, authState) {
                    final user = authState is AuthAuthenticated
                        ? authState.user
                        : null;
                    final isAdminOrManager =
                        user != null && (user.isAdmin || user.isManager);
                    final isSpecialistCombo =
                        user != null && user.isSiteEngineer && user.isDesigner;
                    if (user != null &&
                        user.isSiteEngineer &&
                        !user.isDesigner &&
                        !isAdminOrManager) {
                      return BlocProvider(
                        create: (context) =>
                            ProjectsBloc(repository: ProjectsRepositoryImpl())
                              ..add(
                                LoadProjects(
                                  type: ProjectType.execution.apiValue,
                                ),
                              ),
                        child: const ProjectsListPage(
                          title: 'مشاريع التنفيذ',
                          emptyMessage: 'لا توجد مشاريع تنفيذ',
                          initialProjectType: ProjectType.execution,
                          showArchiveActions: false,
                          showStatusActions: false,
                        ),
                      );
                    }
                    if (isSpecialistCombo) {
                      return BlocProvider(
                        create: (context) =>
                            ProjectsBloc(repository: ProjectsRepositoryImpl())
                              ..add(
                                LoadProjects(
                                  type: ProjectType.execution.apiValue,
                                ),
                              ),
                        child: const ProjectsListPage(
                          title: 'مشاريع التنفيذ',
                          emptyMessage: 'لا توجد مشاريع تنفيذ',
                          initialProjectType: ProjectType.execution,
                          showArchiveActions: false,
                          showStatusActions: false,
                        ),
                      );
                    }
                    if (user != null &&
                        user.isDesigner &&
                        !user.isSiteEngineer &&
                        !isAdminOrManager) {
                      return BlocProvider(
                        create: (context) => ProjectsBloc(
                          repository: ProjectsRepositoryImpl(),
                        )..add(LoadProjects(type: ProjectType.design.apiValue)),
                        child: const ProjectsListPage(
                          title: 'مشاريع التصميم',
                          emptyMessage: 'لا توجد مشاريع تصميم',
                          initialProjectType: ProjectType.design,
                          showArchiveActions: false,
                          showStatusActions: false,
                          useDesignStatusLabels: true,
                        ),
                      );
                    }
                    if (user != null && (!user.isAdmin || isSpecialistCombo)) {
                      return BlocProvider(
                        create: (context) =>
                            ProjectsBloc(repository: ProjectsRepositoryImpl())
                              ..add(const LoadProjects()),
                        child: const ProjectsListPage(
                          title: 'المشاريع',
                          emptyMessage: 'لا توجد مشاريع',
                        ),
                      );
                    }
                    return const DashboardPage();
                  },
                ),
              );
            },
          ),

          // Project Details (must come before /projects to avoid route conflict)
          GoRoute(
            path: AppRoutes.archivedProjects,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: BlocProvider(
                create: (context) =>
                    ProjectsBloc(repository: ProjectsRepositoryImpl())
                      ..add(const LoadProjects(archived: true)),
                child: const ProjectsListPage(
                  title: 'الأرشيف',
                  emptyMessage: 'لا توجد مشاريع مؤرشفة',
                  showCreateButton: false,
                  showArchiveActions: false,
                  showRestoreActions: true,
                  showStatusActions: false,
                  enableNavigation: true,
                ),
              ),
            ),
          ),

          GoRoute(
            path: AppRoutes.completedProjects,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: BlocProvider(
                create: (context) => ProjectsBloc(
                  repository: ProjectsRepositoryImpl(),
                )..add(const LoadProjects(status: ProjectStatus.completed)),
                child: ProjectsListPage(
                  key: ValueKey(
                    'completed-projects-${state.uri.queryParameters['refresh'] ?? 'initial'}',
                  ),
                  title: 'المشاريع المكتملة',
                  emptyMessage: 'لا توجد مشاريع مكتملة',
                  showCreateButton: false,
                ),
              ),
            ),
          ),

          GoRoute(
            path: AppRoutes.siteEngineerPricingProjects,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: BlocProvider(
                create: (context) =>
                    ProjectsBloc(repository: ProjectsRepositoryImpl())
                      ..add(LoadProjects(type: ProjectType.execution.apiValue)),
                child: const ProjectsListPage(
                  title: 'قيد التسعير أو بانتظار التوقيع',
                  emptyMessage: 'لا توجد مشاريع قيد التسعير أو بانتظار التوقيع',
                  showCreateButton: false,
                  showArchiveActions: false,
                  showStatusActions: false,
                  visibleStatuses: {
                    ProjectStatus.underPricing,
                    ProjectStatus.pendingSignature,
                  },
                ),
              ),
            ),
          ),

          GoRoute(
            path: AppRoutes.designProjects,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: BlocProvider(
                create: (context) =>
                    ProjectsBloc(repository: ProjectsRepositoryImpl())
                      ..add(LoadProjects(type: ProjectType.design.apiValue)),
                child: ProjectsListPage(
                  key: ValueKey(
                    'design-projects-${state.uri.queryParameters['refresh'] ?? 'initial'}',
                  ),
                  title: 'مشاريع التصميم',
                  emptyMessage: 'لا توجد مشاريع تصميم',
                  initialProjectType: ProjectType.design,
                  showArchiveActions: true,
                  showStatusActions: true,
                  useDesignStatusLabels: true,
                ),
              ),
            ),
          ),

          // Project Details (must come before /projects to avoid route conflict)
          GoRoute(
            path: '/projects/:projectId',
            pageBuilder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? '';
              return FadePageTransition(
                key: state.pageKey,
                child: BlocProvider(
                  create: (context) =>
                      ProjectsBloc(repository: ProjectsRepositoryImpl())
                        ..add(const LoadProjects()),
                  child: ProjectDetailsPage(projectId: projectId),
                ),
              );
            },
          ),

          // Projects List
          GoRoute(
            path: AppRoutes.projects,
            pageBuilder: (context, state) {
              return FadePageTransition(
                key: state.pageKey,
                child: BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, authState) {
                    final user = authState is AuthAuthenticated
                        ? authState.user
                        : null;
                    final isAdminOrManager =
                        user != null && (user.isAdmin || user.isManager);
                    final isSpecialistCombo =
                        user != null &&
                        user.isDesigner &&
                        user.isSiteEngineer &&
                        !isAdminOrManager;
                    final isDesignerOnly =
                        user != null &&
                        user.isDesigner &&
                        !user.isSiteEngineer &&
                        !isAdminOrManager;
                    final type = isDesignerOnly
                        ? ProjectType.design
                        : isAdminOrManager
                        ? ProjectType.execution
                        : null;
                    return BlocProvider(
                      create: (context) =>
                          ProjectsBloc(repository: ProjectsRepositoryImpl())
                            ..add(LoadProjects(type: type?.apiValue)),
                      child: ProjectsListPage(
                        key: ValueKey(
                          'projects-${state.uri.queryParameters['refresh'] ?? 'initial'}-${isDesignerOnly
                              ? 'designer'
                              : isSpecialistCombo
                              ? 'combo'
                              : 'all'}',
                        ),
                        title: isDesignerOnly ? 'مشاريع التصميم' : 'المشاريع',
                        emptyMessage: isDesignerOnly
                            ? 'لا توجد مشاريع تصميم'
                            : 'لا توجد مشاريع',
                        initialProjectType: type,
                        showArchiveActions:
                            !isDesignerOnly && !isSpecialistCombo,
                        showStatusActions:
                            !isDesignerOnly && !isSpecialistCombo,
                        useDesignStatusLabels: isDesignerOnly,
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // Gantt Chart
          GoRoute(
            path: AppRoutes.gantt,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const GanttChartPage(),
            ),
          ),

          // Tasks (placeholder)
          GoRoute(
            path: AppRoutes.tasks,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const MyTasksPage(),
            ),
          ),

          // Reports (placeholder)
          GoRoute(
            path: AppRoutes.financial,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const FinancialPage(),
            ),
          ),
          GoRoute(
            path: '/financial/projects/:projectId',
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: ProjectFinancialOverviewPage(
                projectId: state.pathParameters['projectId']!,
              ),
            ),
          ),

          GoRoute(
            path: AppRoutes.reports,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const _PlaceholderPage(
                title: 'التقارير',
                icon: Icons.bar_chart_outlined,
                subtitle: 'قريباً - تقارير وإحصائيات المشاريع',
              ),
            ),
          ),

          // Settings
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const SettingsPage(),
            ),
          ),

          // Notifications
          GoRoute(
            path: AppRoutes.notifications,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const NotificationsPage(),
            ),
          ),

          // Reminders
          GoRoute(
            path: AppRoutes.reminders,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const _PlaceholderPage(
                title: 'التذكيرات',
                icon: Icons.notifications_active_outlined,
                subtitle: 'قريباً - إدارة التذكيرات والمواعيد',
              ),
            ),
          ),

          // Admin Users
          GoRoute(
            path: AppRoutes.adminUsers,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const AdminUsersPage(),
            ),
          ),

          GoRoute(
            path: AppRoutes.subscriptions,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const TenantControlPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.tenantRequests,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const TenantControlPage(requestsOnly: true),
            ),
          ),

          GoRoute(
            path: AppRoutes.recentlyDeleted,
            pageBuilder: (context, state) => FadePageTransition(
              key: state.pageKey,
              child: const RecentlyDeletedPage(),
            ),
          ),

          GoRoute(
            path: AppRoutes.recentlyDeletedLegacy,
            redirect: (_, __) => AppRoutes.recentlyDeleted,
          ),

          // Pricing
          GoRoute(
            path: '/pricing/:projectId',
            onExit: UnderPricingPage.confirmExit,
            pageBuilder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? '';
              return FadePageTransition(
                key: state.pageKey,
                child: UnderPricingPage(
                  projectId: projectId,
                  readOnly: state.uri.queryParameters['readOnly'] == 'true',
                  hideFinancials:
                      state.uri.queryParameters['hideFinancials'] == 'true',
                  initialVersion: int.tryParse(
                    state.uri.queryParameters['version'] ?? '',
                  ),
                ),
              );
            },
          ),

          // Execution
          GoRoute(
            path: '/execution/:projectId',
            pageBuilder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? '';
              return FadePageTransition(
                key: state.pageKey,
                child: ExecutionPage(projectId: projectId),
              );
            },
          ),
        ],
      ),
    ],
    errorPageBuilder: (context, state) =>
        FadePageTransition(key: state.pageKey, child: const ErrorPage()),
  );
}

// Placeholder page for features not yet implemented
class _PlaceholderPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String subtitle;

  const _PlaceholderPage({
    required this.title,
    required this.icon,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.of(context).scaffoldBackground,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.of(context).border),
            ),
            child: Icon(
              icon,
              size: 64,
              color: AppColors.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            ArabicNumberTransformer.transform(title),
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            ArabicNumberTransformer.transform(subtitle),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
