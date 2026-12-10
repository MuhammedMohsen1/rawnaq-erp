import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rawnaq/core/widgets/app_toast.dart';

import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/routing/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../projects/data/repositories/projects_repository_impl.dart';
import '../../../projects/domain/entities/project_entity.dart';
import '../../../projects/domain/enums/project_type.dart';
import '../../../projects/presentation/widgets/project_card_dialogs.dart';
import '../../../projects/presentation/widgets/project_list_item_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! AuthAuthenticated) return const SizedBox.shrink();
    final user = auth.user;
    return _FavoriteProjectsView(
      key: ValueKey(user.id),
      canArchiveOrDelete: user.isAdmin,
      showStatusActions:
          user.isAdmin ||
          user.isManager ||
          (!user.isDesigner && !user.isSiteEngineer),
    );
  }
}

class _FavoriteProjectsView extends StatefulWidget {
  final bool canArchiveOrDelete;
  final bool showStatusActions;

  const _FavoriteProjectsView({
    super.key,
    required this.canArchiveOrDelete,
    required this.showStatusActions,
  });

  @override
  State<_FavoriteProjectsView> createState() => _FavoriteProjectsViewState();
}

class _FavoriteProjectsViewState extends State<_FavoriteProjectsView> {
  final _repository = ProjectsRepositoryImpl();
  late var _favorites = _repository.getFavoriteProjects();

  Future<void> _refresh() async {
    final favorites = _repository.getFavoriteProjects();
    setState(() {
      _favorites = favorites;
    });
    await favorites;
  }

  Future<bool> _setFavorite(ProjectEntity project, bool isFavorite) async {
    final result = await _repository.setProjectFavorite(project.id, isFavorite);
    return result.fold((_) => false, (saved) {
      if (saved.isFavorite != isFavorite) return false;
      if (mounted && !saved.isFavorite) _removeCard(saved.id);
      return true;
    });
  }

  void _removeCard(String id) {
    final updated = _favorites.then(
      (result) => result.map(
        (projects) => projects.where((project) => project.id != id).toList(),
      ),
    );
    setState(() {
      _favorites = updated;
    });
  }

  Future<void> _saveProject(ProjectEntity project) async {
    final result = await _repository.updateProject(project);
    if (!mounted) return;

    await result.fold(
      (_) async => _showError('تعذّر حفظ تعديلات المشروع'),
      (_) => _refresh(),
    );
  }

  Future<void> _archiveOrDelete(ProjectEntity project) async {
    final result = await _repository.deleteProject(project.id);
    if (!mounted) return;

    result.fold(
      (_) => _showError('تعذّر نقل المشروع من القوائم النشطة'),
      (_) => _removeCard(project.id),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      AppToast.build(tone: ToastTone.error, content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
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
                      title: 'مشاريع التنفيذ',
                      onFavoriteChanged: _setFavorite,
                      onSave: _saveProject,
                      onArchiveOrDelete: widget.canArchiveOrDelete
                          ? _archiveOrDelete
                          : null,
                      onStatusChanged: widget.showStatusActions
                          ? _refresh
                          : null,
                      emptyMessage: 'لا توجد مشاريع تنفيذ مفضلة',
                      projects: projects
                          .where(
                            (project) => project.type == ProjectType.execution,
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    _FavoriteProjectSection(
                      title: 'مشاريع التصميم',
                      onFavoriteChanged: _setFavorite,
                      onSave: _saveProject,
                      onArchiveOrDelete: widget.canArchiveOrDelete
                          ? _archiveOrDelete
                          : null,
                      onStatusChanged: widget.showStatusActions
                          ? _refresh
                          : null,
                      emptyMessage: 'لا توجد مشاريع تصميم مفضلة',
                      projects: projects
                          .where(
                            (project) => project.type == ProjectType.design,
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
  final ProjectFavoriteAction onFavoriteChanged;
  final ValueChanged<ProjectEntity> onSave;
  final ValueChanged<ProjectEntity>? onArchiveOrDelete;
  final VoidCallback? onStatusChanged;

  const _FavoriteProjectSection({
    required this.title,
    required this.emptyMessage,
    required this.projects,
    required this.onFavoriteChanged,
    required this.onSave,
    required this.onArchiveOrDelete,
    required this.onStatusChanged,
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
              final grid = ProjectListCardGrid(context, constraints.maxWidth);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: grid.delegate,
                itemCount: projects.length,
                itemBuilder: (context, index) {
                  final project = projects[index];
                  return ProjectListItemCard(
                    key: ValueKey(project.id),
                    project: project,
                    compact: grid.compact,
                    enableNavigation: true,
                    showArchiveActions: onArchiveOrDelete != null,
                    showRestoreActions: false,
                    showStatusActions: onStatusChanged != null,
                    onNavigate: (project) =>
                        context.push(AppRoutes.projectWorkspace(project)),
                    onEdit: (project) => ProjectCardDialogs.edit(
                      context,
                      project,
                      onSave: onSave,
                    ),
                    onFavoriteChanged: onFavoriteChanged,
                    onArchive: onArchiveOrDelete == null
                        ? null
                        : (project) => ProjectCardDialogs.archive(
                            context,
                            project,
                            onConfirm: () => onArchiveOrDelete?.call(project),
                          ),
                    onDelete: onArchiveOrDelete == null
                        ? null
                        : (project) => ProjectCardDialogs.delete(
                            context,
                            project,
                            onConfirm: () => onArchiveOrDelete?.call(project),
                          ),
                    onRestore: null,
                    onMoveToExecution: onStatusChanged == null
                        ? null
                        : (project) => ProjectCardDialogs.moveToExecution(
                            context,
                            project,
                            onChanged: onStatusChanged!,
                          ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}
