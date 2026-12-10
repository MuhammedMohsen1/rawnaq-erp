import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/routing/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../projects/data/repositories/projects_repository_impl.dart';
import '../../../projects/domain/entities/project_entity.dart';
import '../../../projects/domain/enums/project_status.dart';
import '../../../projects/domain/enums/project_type.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! AuthAuthenticated) return const SizedBox.shrink();
    return _FavoriteProjectsView(
      key: ValueKey(auth.user.id),
      showOverview: auth.user.isAdmin,
    );
  }
}

class _FavoriteProjectsView extends StatefulWidget {
  final bool showOverview;

  const _FavoriteProjectsView({super.key, required this.showOverview});

  @override
  State<_FavoriteProjectsView> createState() => _FavoriteProjectsViewState();
}

class _FavoriteProjectsViewState extends State<_FavoriteProjectsView> {
  final _repository = ProjectsRepositoryImpl();
  late var _favorites = _repository.getFavoriteProjects();

  Future<void> _refresh() async {
    final favorites = _repository.getFavoriteProjects();
    setState(() => _favorites = favorites);
    await favorites;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'الصفحة الرئيسية',
                style: AppTextStyles.of(context).pageTitle,
              ),
              IconButton(
                tooltip: 'تحديث المفضلة',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
              if (widget.showOverview)
                TextButton(
                  onPressed: () => context.push(AppRoutes.dashboardOverview),
                  child: const Text('نظرة عامة'),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FutureBuilder(
            future: _favorites,
            builder: (context, snapshot) {
              final result = snapshot.data;
              if (result == null) {
                return const Center(child: CircularProgressIndicator());
              }

              return result.fold(
                (failure) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تعذّر تحميل المشاريع المفضلة'),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
                (projects) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FavoriteProjectSection(
                      title: 'مشاريع التصميم',
                      emptyMessage: 'لا توجد مشاريع تصميم مفضلة',
                      projects: projects
                          .where(
                            (project) => project.type == ProjectType.design,
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    _FavoriteProjectSection(
                      title: 'مشاريع التنفيذ',
                      emptyMessage: 'لا توجد مشاريع تنفيذ مفضلة',
                      projects: projects
                          .where(
                            (project) => project.type == ProjectType.execution,
                          )
                          .toList(),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FavoriteProjectSection extends StatelessWidget {
  final String title;
  final String emptyMessage;
  final List<ProjectEntity> projects;

  const _FavoriteProjectSection({
    required this.title,
    required this.emptyMessage,
    required this.projects,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.of(context).sectionTitle),
        const SizedBox(height: 12),
        if (projects.isEmpty)
          Text(emptyMessage, style: AppTextStyles.of(context).bodyMedium)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final columns = constraints.maxWidth < 620 ? 1 : 2;
              final width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final project in projects)
                    SizedBox(
                      width: width,
                      child: _FavoriteProjectCard(project),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _FavoriteProjectCard extends StatelessWidget {
  final ProjectEntity project;

  const _FavoriteProjectCard(this.project);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final client = project.clientName?.trim() ?? '';
    return Card(
      margin: EdgeInsets.zero,
      color: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.border),
      ),
      child: ListTile(
        leading: Icon(Icons.star_rounded, color: colors.warning),
        title: Text(project.name),
        subtitle: Text(
          client.isEmpty
              ? project.status.arabicName
              : '$client · ${project.status.arabicName}',
        ),
        trailing: const Icon(Icons.open_in_new_rounded),
        onTap: () => context.push(AppRoutes.projectWorkspace(project)),
      ),
    );
  }
}
