import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../../../core/routing/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/enums/project_type.dart';
import '../bloc/projects_bloc.dart';
import '../bloc/projects_event.dart';
import '../bloc/projects_state.dart';
import '../widgets/create_project_dialog.dart';
import '../widgets/project_card_dialogs.dart';
import '../widgets/projects_confirm_action_dialog.dart';
import '../widgets/projects_list_view.dart';

const int _pageSize = 12;
const Set<ProjectStatus> _pricingPipelineStatuses = {
  ProjectStatus.underPricing,
  ProjectStatus.pendingSignature,
};

class ProjectsListPage extends StatefulWidget {
  final String title;
  final String emptyMessage;
  final bool showCreateButton;
  final ProjectType? initialProjectType;
  final bool showArchiveActions;
  final bool showRestoreActions;
  final bool showStatusActions;
  final bool enableNavigation;
  final Set<ProjectStatus>? visibleStatuses;
  final bool useDesignStatusLabels;

  const ProjectsListPage({
    super.key,
    this.title = 'المشاريع',
    this.emptyMessage = 'لا توجد مشاريع',
    this.showCreateButton = true,
    this.initialProjectType,
    this.showArchiveActions = true,
    this.showRestoreActions = false,
    this.showStatusActions = true,
    this.enableNavigation = true,
    this.visibleStatuses,
    this.useDesignStatusLabels = false,
  });

  @override
  State<ProjectsListPage> createState() => _ProjectsListPageState();
}

class _ProjectsListPageState extends State<ProjectsListPage> {
  ProjectStatus? _selectedStatus;
  String _lastProjectsSignature = '';
  ProjectsLoaded? _lastLoadedState;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  late final PagingController<int, ProjectEntity> _pagingController =
      PagingController<int, ProjectEntity>(
        getNextPageKey: (state) {
          if (state.lastPageIsEmpty) return null;
          return state.items?.length ?? 0;
        },
        fetchPage: _fetchPage,
      );

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _pagingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProjectsBloc, ProjectsState>(
      listener: _onProjectsStateChanged,
      builder: (context, state) {
        final authState = context.watch<AuthBloc>().state;
        final isAdmin =
            authState is AuthAuthenticated && authState.user.isAdmin;
        final canCreate =
            widget.showCreateButton &&
            authState is AuthAuthenticated &&
            authState.user.canCreateProjects;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: ProjectsListView(
                title: widget.title,
                emptyMessage: widget.emptyMessage,
                showArchiveActions: widget.showArchiveActions,
                showRestoreActions: widget.showRestoreActions,
                showStatusActions: widget.showStatusActions,
                enableNavigation: widget.enableNavigation,
                visibleStatuses: widget.visibleStatuses,
                useDesignStatusLabels: widget.useDesignStatusLabels,
                selectedStatus: _selectedStatus,
                searchController: _searchController,
                onSearchChanged: _onSearchChanged,
                onClearSearch: _clearSearch,
                onSelectStatus: _selectStatus,
                onCreateTap: canCreate
                    ? () => _showCreateDialog(context)
                    : null,
                onRetry: () {
                  _reloadCurrentList(context);
                  _pagingController.refresh();
                },
                loadedState: state is ProjectsLoaded ? state : _lastLoadedState,
                isReloading:
                    state is ProjectsLoading && _lastLoadedState != null,
                pagingController: _pagingController,
                onFetchPage: _fetchPage,
                onNavigate: (project) => _navigate(context, project),
                onEdit: (project) => ProjectCardDialogs.edit(
                  context,
                  project,
                  onSave: (updated) =>
                      context.read<ProjectsBloc>().add(UpdateProject(updated)),
                ),
                onFavoriteChanged: (project, isFavorite) => context
                    .read<ProjectsBloc>()
                    .setProjectFavorite(project.id, isFavorite),
                onArchive: widget.showArchiveActions && isAdmin
                    ? (project) => ProjectCardDialogs.archive(
                        context,
                        project,
                        onConfirm: () => context.read<ProjectsBloc>().add(
                          DeleteProject(project.id),
                        ),
                      )
                    : null,
                onDelete: widget.showArchiveActions && isAdmin
                    ? (project) => ProjectCardDialogs.delete(
                        context,
                        project,
                        onConfirm: () => context.read<ProjectsBloc>().add(
                          DeleteProject(project.id),
                        ),
                      )
                    : null,
                onRestore: widget.showRestoreActions
                    ? (project) =>
                          _showRestoreDialog(context, project.id, project.name)
                    : null,
                onMoveToExecution: widget.showStatusActions
                    ? (project) =>
                          project.status == ProjectStatus.pendingSignature
                          ? ProjectCardDialogs.moveToExecution(
                              context,
                              project,
                              onChanged: () => context.read<ProjectsBloc>().add(
                                const RefreshProjects(),
                              ),
                            )
                          : null
                    : null,
                onClearFilters: () => _selectStatus(null),
              ),
            ),
          ),
        );
      },
    );
  }

  void _onProjectsStateChanged(BuildContext context, ProjectsState state) {
    if (state is! ProjectsLoaded) return;

    _lastLoadedState = state;
    final signature = _signatureOf(state.filteredProjects);
    if (signature == _lastProjectsSignature) return;

    _lastProjectsSignature = signature;
    _pagingController.refresh();
  }

  void _reloadCurrentList(BuildContext context) {
    final state = context.read<ProjectsBloc>().state;
    if (state is ProjectsLoaded) {
      context.read<ProjectsBloc>().add(
        LoadProjects(
          status: state.statusFilter,
          type: state.typeFilter,
          managerId: state.managerFilter,
          teamMemberId: state.teamMemberFilter,
          searchQuery: state.searchQuery,
          archived: state.archived,
          assignedToMe: state.assignedToMe,
          page: 1,
          limit: state.pageSize,
        ),
      );
      return;
    }

    context.read<ProjectsBloc>().add(const LoadProjects());
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      context.read<ProjectsBloc>().add(SearchProjects(query));
    });
    setState(() {});
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    context.read<ProjectsBloc>().add(const SearchProjects(''));
    setState(() {});
  }

  List<ProjectEntity> _currentFilteredProjects() {
    final state = context.read<ProjectsBloc>().state;
    if (state is! ProjectsLoaded) return const <ProjectEntity>[];
    return _applyStatusFilter(
      _applyVisibleStatusFilter(state.filteredProjects),
    );
  }

  List<ProjectEntity> _applyVisibleStatusFilter(List<ProjectEntity> projects) {
    final visibleStatuses = widget.visibleStatuses;
    if (visibleStatuses == null || visibleStatuses.isEmpty) return projects;

    return projects
        .where((project) => visibleStatuses.contains(project.status))
        .toList();
  }

  List<ProjectEntity> _applyStatusFilter(List<ProjectEntity> projects) {
    final selectedStatus = _selectedStatus;
    if (selectedStatus == null) return projects;

    if (selectedStatus == ProjectStatus.underPricing) {
      return projects
          .where((project) => _pricingPipelineStatuses.contains(project.status))
          .toList();
    }

    return projects
        .where((project) => project.status == selectedStatus)
        .toList();
  }

  Future<List<ProjectEntity>> _fetchPage(int offset) async {
    var projects = _currentFilteredProjects();

    if (offset < projects.length) {
      return _slicePage(projects, offset);
    }

    final bloc = context.read<ProjectsBloc>();
    final beforeCount = projects.length;
    final currentState = bloc.state;

    if (currentState is ProjectsLoaded && !currentState.isLoadingMore) {
      bloc.add(const LoadMoreProjects());
    }

    try {
      final loadedState = await bloc.stream
          .where((state) => state is ProjectsLoaded)
          .map((state) => state as ProjectsLoaded)
          .firstWhere((state) {
            final updatedCount = _applyStatusFilter(
              _applyVisibleStatusFilter(state.filteredProjects),
            ).length;
            return updatedCount > beforeCount || !state.isLoadingMore;
          })
          .timeout(const Duration(seconds: 1));

      projects = _applyStatusFilter(
        _applyVisibleStatusFilter(loadedState.filteredProjects),
      );
    } on TimeoutException {
      projects = _currentFilteredProjects();
    }

    if (offset >= projects.length) {
      return const <ProjectEntity>[];
    }

    return _slicePage(projects, offset);
  }

  List<ProjectEntity> _slicePage(List<ProjectEntity> projects, int offset) {
    final end = math.min(offset + _pageSize, projects.length);
    return projects.sublist(offset, end);
  }

  String _signatureOf(List<ProjectEntity> projects) {
    return projects
        .map(
          (project) =>
              '${project.id}:${project.name}:${project.status.name}:${project.archived}:${project.isFavorite}:${project.clientName ?? ''}:${project.clientGender ?? ''}:${project.clientNickname ?? ''}:${project.clientContacts.length}:${project.googleMapLink ?? ''}:${project.startDate.toIso8601String()}:${project.endDate.toIso8601String()}:${project.hasStartDate}:${project.hasEndDate}:${project.totalCost}:${project.totalPrice}:${project.totalAmountAfterDeduction}:${project.totalReceived}:${project.totalExpenses}:${project.lastEditAt?.toIso8601String() ?? ''}:${project.teamMembers?.length ?? 0}',
        )
        .join('|');
  }

  void _selectStatus(ProjectStatus? status) {
    if (_selectedStatus == status) return;

    setState(() {
      _selectedStatus = status;
    });

    _pagingController.refresh();
  }

  void _navigate(BuildContext context, ProjectEntity project) {
    context.push(AppRoutes.projectWorkspace(project));
  }

  void _showCreateDialog(BuildContext context) {
    final bloc = context.read<ProjectsBloc>();

    showDialog(
      context: context,
      builder: (_) {
        return BlocProvider.value(
          value: bloc,
          child: CreateProjectDialog(initialType: widget.initialProjectType),
        );
      },
    );
  }

  void _showRestoreDialog(BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (_) {
        return ProjectsConfirmActionDialog(
          icon: Icons.unarchive_outlined,
          iconColor: Colors.green,
          title: 'استعادة المشروع',
          message: 'هل تريد استعادة "$name" وإعادته إلى قوائم المشاريع النشطة؟',
          confirmLabel: 'استعادة',
          onConfirm: () => context.read<ProjectsBloc>().add(RestoreProject(id)),
        );
      },
    );
  }
}
