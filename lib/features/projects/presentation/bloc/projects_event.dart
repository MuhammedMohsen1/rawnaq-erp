import 'package:equatable/equatable.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/enums/project_status.dart';

/// Base class for all project events
abstract class ProjectsEvent extends Equatable {
  const ProjectsEvent();

  @override
  List<Object?> get props => [];
}

/// Load projects with optional filters
class LoadProjects extends ProjectsEvent {
  final ProjectStatus? status;
  final String? type;
  final String? managerId;
  final String? teamMemberId;
  final String? searchQuery;
  final bool archived;
  final bool assignedToMe;
  final int? page;
  final int? limit;

  const LoadProjects({
    this.status,
    this.type,
    this.managerId,
    this.teamMemberId,
    this.searchQuery,
    this.archived = false,
    this.assignedToMe = false,
    this.page,
    this.limit,
  });

  @override
  List<Object?> get props => [
    status,
    type,
    managerId,
    teamMemberId,
    searchQuery,
    archived,
    assignedToMe,
    page,
    limit,
  ];
}

class LoadMoreProjects extends ProjectsEvent {
  const LoadMoreProjects();
}

/// Refresh projects list
class RefreshProjects extends ProjectsEvent {
  const RefreshProjects();
}

/// Search projects by query
class SearchProjects extends ProjectsEvent {
  final String query;

  const SearchProjects(this.query);

  @override
  List<Object?> get props => [query];
}

/// Filter projects by status
class FilterByStatus extends ProjectsEvent {
  final ProjectStatus? status;

  const FilterByStatus(this.status);

  @override
  List<Object?> get props => [status];
}

/// Filter projects by manager
class FilterByManager extends ProjectsEvent {
  final String? managerId;

  const FilterByManager(this.managerId);

  @override
  List<Object?> get props => [managerId];
}

/// Filter projects by team member
class FilterByTeamMember extends ProjectsEvent {
  final String? teamMemberId;

  const FilterByTeamMember(this.teamMemberId);

  @override
  List<Object?> get props => [teamMemberId];
}

/// Clear all filters
class ClearFilters extends ProjectsEvent {
  const ClearFilters();
}

/// Create a new project
class CreateProject extends ProjectsEvent {
  final ProjectEntity project;

  const CreateProject(this.project);

  @override
  List<Object?> get props => [project];
}

/// Create a new project with full data
class CreateProjectWithData extends ProjectsEvent {
  final String name;
  final String? description;
  final String type; // 'DESIGN' or 'EXECUTION'
  final String primaryDepartmentId;
  final String? clientName;
  final String? clientNickname;
  final String? clientPhone;
  final List<ProjectPhoneContact> clientContacts;
  final String? clientEmail;
  final String? googleMapLink;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? deadline;
  final int progress;
  final double projectValue;
  final List<ProjectInstallment> installments;

  const CreateProjectWithData({
    required this.name,
    this.description,
    required this.type,
    required this.primaryDepartmentId,
    this.clientName,
    this.clientNickname,
    this.clientPhone,
    this.clientContacts = const [],
    this.clientEmail,
    this.googleMapLink,
    this.startDate,
    this.endDate,
    this.deadline,
    this.progress = 0,
    this.projectValue = 0,
    this.installments = const [],
  });

  @override
  List<Object?> get props => [
    name,
    description,
    type,
    primaryDepartmentId,
    clientName,
    clientNickname,
    clientPhone,
    clientContacts,
    clientEmail,
    googleMapLink,
    startDate,
    endDate,
    deadline,
    progress,
    projectValue,
    installments,
  ];
}

/// Update an existing project
class UpdateProject extends ProjectsEvent {
  final ProjectEntity project;

  final bool? isFavorite;

  const UpdateProject(this.project, {this.isFavorite});

  @override
  List<Object?> get props => [project, isFavorite];
}

/// Delete a project
class DeleteProject extends ProjectsEvent {
  final String projectId;

  const DeleteProject(this.projectId);

  @override
  List<Object?> get props => [projectId];
}

/// Restore an archived project
class RestoreProject extends ProjectsEvent {
  final String projectId;

  const RestoreProject(this.projectId);

  @override
  List<Object?> get props => [projectId];
}

/// Update project status
class UpdateProjectStatus extends ProjectsEvent {
  final String projectId;
  final ProjectStatus status;
  final String? notes;

  const UpdateProjectStatus({
    required this.projectId,
    required this.status,
    this.notes,
  });

  @override
  List<Object?> get props => [projectId, status, notes];
}

/// Load team members
class LoadTeamMembers extends ProjectsEvent {
  const LoadTeamMembers();
}

/// Load project statistics
class LoadStatistics extends ProjectsEvent {
  const LoadStatistics();
}

/// Change view mode (table/cards)
class ChangeViewMode extends ProjectsEvent {
  final bool isTableView;

  const ChangeViewMode(this.isTableView);

  @override
  List<Object?> get props => [isTableView];
}
