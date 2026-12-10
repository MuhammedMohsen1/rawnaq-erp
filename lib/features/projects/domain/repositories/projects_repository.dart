import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/project_entity.dart';
import '../entities/project_attachment_entity.dart';
import '../entities/team_member_entity.dart';
import '../enums/project_status.dart';

/// Repository interface for projects
abstract class ProjectsRepository {
  /// Get all projects with optional filters
  Future<Either<Failure, PaginatedProjectsResult>> getProjects({
    ProjectStatus? status,
    String? type,
    String? managerId,
    String? teamMemberId,
    String? searchQuery,
    bool archived = false,
    bool assignedToMe = false,
    int? page,
    int? limit,
  });

  /// Update project status
  Future<Either<Failure, ProjectEntity>> updateProjectStatus(
    String id,
    ProjectStatus status, {
    String? notes,
  });

  /// Get a single project by ID
  Future<Either<Failure, ProjectEntity>> getProjectById(String id);

  /// Create a new project
  Future<Either<Failure, ProjectEntity>> createProject(ProjectEntity project);

  /// Update an existing project
  Future<Either<Failure, ProjectEntity>> updateProject(ProjectEntity project);

  Future<Either<Failure, ProjectEntity>> setProjectFavorite(
    String id,
    bool isFavorite,
  );

  /// Delete a project
  Future<Either<Failure, void>> deleteProject(String id);

  /// Restore an archived project
  Future<Either<Failure, ProjectEntity>> restoreProject(String id);

  Future<Either<Failure, List<ProjectAttachmentEntity>>> getProjectAttachments(
    String projectId,
  );

  Future<Either<Failure, List<ProjectAttachmentEntity>>>
  uploadProjectAttachments(
    String projectId,
    List<String> filePaths, {
    List<MapEntry<String, List<int>>>? fileBytes,
  });

  Future<Either<Failure, ProjectAttachmentEntity>> replaceProjectAttachment(
    String projectId,
    String attachmentId, {
    required List<int> fileBytes,
    required String fileName,
  });

  Future<Either<Failure, void>> deleteProjectAttachment(
    String projectId,
    String attachmentId,
  );

  /// Get all team members
  Future<Either<Failure, List<TeamMemberEntity>>> getTeamMembers();

  /// Get team members for a specific project
  Future<Either<Failure, List<TeamMemberEntity>>> getProjectTeamMembers(
    String projectId,
  );

  /// Get project statistics
  Future<Either<Failure, ProjectStatistics>> getProjectStatistics();
}

class PaginatedProjectsResult {
  final List<ProjectEntity> projects;
  final int total;
  final int page;
  final int limit;

  const PaginatedProjectsResult({
    required this.projects,
    required this.total,
    required this.page,
    required this.limit,
  });

  int get totalPages {
    if (limit <= 0) return 1;
    final pages = (total / limit).ceil();
    return pages > 0 ? pages : 1;
  }
}

/// Statistics about projects
class ProjectStatistics {
  final int total;
  final int active;
  final int completed;
  final int delayed;
  final int onHold;

  const ProjectStatistics({
    required this.total,
    required this.active,
    required this.completed,
    required this.delayed,
    required this.onHold,
  });

  factory ProjectStatistics.empty() {
    return const ProjectStatistics(
      total: 0,
      active: 0,
      completed: 0,
      delayed: 0,
      onHold: 0,
    );
  }
}
