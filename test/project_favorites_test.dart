import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rawnaq/core/di/injection_container.dart';
import 'package:rawnaq/core/network/dio_helper.dart';
import 'package:rawnaq/core/routing/app_router.dart';
import 'package:rawnaq/features/auth/domain/entities/user.dart';
import 'package:rawnaq/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rawnaq/features/dashboard/presentation/pages/home_page.dart';
import 'package:rawnaq/features/projects/data/models/project_model.dart';
import 'package:rawnaq/features/projects/data/repositories/projects_repository_impl.dart';
import 'package:rawnaq/features/projects/domain/entities/project_entity.dart';
import 'package:rawnaq/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:rawnaq/features/projects/presentation/bloc/projects_state.dart';
import 'package:rawnaq/features/projects/presentation/pages/projects_list_page.dart';
import 'package:rawnaq/features/projects/presentation/widgets/edit_project_dialog.dart';
import 'package:rawnaq/features/projects/presentation/widgets/projects_confirm_action_dialog.dart';
import 'package:rawnaq/features/projects/presentation/widgets/project_list_item_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _TestAuthBloc()
    : super(
        AuthAuthenticated(
          user: User(
            id: 'person',
            email: 'person@example.test',
            name: 'Person',
            role: 'admin',
            isActive: true,
            createdAt: DateTime(2026),
          ),
          token: 'test',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LoadedProjectsBloc extends ProjectsBloc {
  _LoadedProjectsBloc(ProjectEntity project)
    : super(repository: ProjectsRepositoryImpl()) {
    emit(ProjectsLoaded(projects: [project], filteredProjects: [project]));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setupDI();
  });

  tearDown(() => getIt.reset());

  testWidgets('home separates favorites and opens the execution workspace', (
    tester,
  ) async {
    Map<String, dynamic>? removal;
    DioHelper.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.method == 'PATCH') {
            expect(request.path, '/projects/design-1');
            removal = Map<String, dynamic>.from(request.data as Map);
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {
                  'data': {
                    'id': 'design-1',
                    'name': 'Favorite design',
                    ...removal!,
                  },
                },
              ),
            );
            return;
          }
          expect(request.queryParameters['favoritesOnly'], 'true');
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'data': {
                  'total': 3,
                  'projects': [
                    {
                      'id': 'design-1',
                      'name': 'Favorite design',
                      'type': 'DESIGN',
                      'isFavorite': true,
                    },
                    {
                      'id': 'execution-1',
                      'name': 'Favorite execution',
                      'type': 'EXECUTION',
                      'status': 'EXECUTION',
                      'isFavorite': true,
                    },
                    {'id': 'other', 'name': 'Ordinary project'},
                  ],
                },
              },
            ),
          );
        },
      ),
    );

    final router = GoRouter(
      initialLocation: AppRoutes.dashboard,
      routes: [
        GoRoute(
          path: AppRoutes.dashboard,
          builder: (_, _) => const Scaffold(body: HomePage()),
        ),
        GoRoute(
          path: AppRoutes.execution('execution-1'),
          builder: (_, _) => const Scaffold(body: Text('Opened execution')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>(
        create: (_) => _TestAuthBloc(),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('نظرة عامة'), findsNothing);
    expect(find.text('مشاريع التصميم'), findsOneWidget);
    expect(find.text('مشاريع التنفيذ'), findsOneWidget);
    expect(find.text('Favorite design'), findsOneWidget);
    expect(find.byType(ProjectListItemCard), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('مشاريع التنفيذ')).dy,
      lessThan(tester.getTopLeft(find.text('مشاريع التصميم')).dy),
    );
    expect(find.text('Ordinary project'), findsNothing);
    final designCard = find.ancestor(
      of: find.text('Favorite design'),
      matching: find.byType(ProjectListItemCard),
    );
    final designMenu = find.descendant(
      of: designCard,
      matching: find.byTooltip('خيارات المشروع'),
    );
    Future<void> openDesignMenu() async {
      await tester.ensureVisible(designMenu);
      await tester.tap(designMenu);
      await tester.pumpAndSettle();
    }

    await openDesignMenu();
    await tester.tap(find.text('تعديل'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProjectDialog), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    for (final action in ['أرشفة المشروع', 'حذف المشروع']) {
      await openDesignMenu();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectsConfirmActionDialog), findsOneWidget);
      expect(find.text('تأكيد $action'), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
    }

    await openDesignMenu();
    await tester.tap(find.text('إزالة من المفضلة'));
    await tester.pumpAndSettle();
    expect(removal, {'isFavorite': false});
    expect(find.text('Favorite design'), findsNothing);
    expect(find.text('لا توجد مشاريع تصميم مفضلة'), findsOneWidget);
    await tester.tap(find.text('Favorite execution'));
    await tester.pumpAndSettle();
    expect(find.text('Opened execution'), findsOneWidget);
  });

  testWidgets('project three-dot menu adds a favorite', (tester) async {
    Map<String, dynamic>? update;
    DioHelper.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.method == 'PATCH') {
            update = Map<String, dynamic>.from(request.data as Map);
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'data': {'id': 'project', 'name': 'Project', ...?update},
              },
            ),
          );
        },
      ),
    );
    final project = ProjectModel.fromJson({'id': 'project', 'name': 'Project'});
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(create: (_) => _TestAuthBloc()),
          BlocProvider<ProjectsBloc>(
            create: (_) => _LoadedProjectsBloc(project),
          ),
        ],
        child: const MaterialApp(home: ProjectsListPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('خيارات المشروع'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة للمفضلة'));
    await tester.pumpAndSettle();
    expect(update, {'isFavorite': true});
    await tester.tap(find.byTooltip('خيارات المشروع'));
    await tester.pumpAndSettle();
    expect(find.text('إزالة من المفضلة'), findsOneWidget);
  });

  test('favorite writes do not send project metadata', () async {
    final payloads = <Map<String, dynamic>>[];
    DioHelper.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final data = Map<String, dynamic>.from(request.data as Map);
          payloads.add(data);
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'data': {'id': 'project', 'name': 'Project', ...data},
              },
            ),
          );
        },
      ),
    );
    final repository = ProjectsRepositoryImpl();
    final project = ProjectModel.fromJson({'id': 'project', 'name': 'Project'});

    await repository.updateProject(project);
    final saved = await repository.setProjectFavorite(project.id, true);
    await repository.setProjectFavorite(project.id, false);

    expect(payloads.first.containsKey('isFavorite'), isFalse);
    expect(payloads[1], {'isFavorite': true});
    expect(payloads[2], {'isFavorite': false});
    expect(saved.fold((_) => false, (project) => project.isFavorite), isTrue);
  });
}
