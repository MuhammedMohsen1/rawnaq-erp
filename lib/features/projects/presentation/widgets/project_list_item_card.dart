import 'package:rawnaq/core/widgets/app_toast.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/enums/project_type.dart';
import '../widgets/project_list_item_card_support_widgets.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

typedef ProjectFavoriteAction =
    Future<bool> Function(ProjectEntity project, bool isFavorite);

class ProjectListCardGrid {
  final bool compact;
  final SliverGridDelegate delegate;

  const ProjectListCardGrid._(this.compact, this.delegate);

  factory ProjectListCardGrid(BuildContext context, double width) {
    final compact = width < 680 || ResponsiveLayout.isMobile(context);
    return ProjectListCardGrid._(
      compact,
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: compact ? width : 390,
        mainAxisExtent:
            (compact ? 158 : 190) + MediaQuery.textScalerOf(context).scale(18),
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
    );
  }
}

class ProjectListItemCard extends StatefulWidget {
  final ProjectEntity project;
  final bool compact;
  final bool enableNavigation;
  final bool showArchiveActions;
  final bool showRestoreActions;
  final bool showStatusActions;
  final ValueChanged<ProjectEntity> onNavigate;
  final ValueChanged<ProjectEntity>? onEdit;
  final ProjectFavoriteAction? onFavoriteChanged;
  final ValueChanged<ProjectEntity>? onArchive;
  final ValueChanged<ProjectEntity>? onDelete;
  final ValueChanged<ProjectEntity>? onRestore;
  final ValueChanged<ProjectEntity>? onMoveToExecution;

  const ProjectListItemCard({
    super.key,
    required this.project,
    required this.compact,
    required this.enableNavigation,
    required this.showArchiveActions,
    required this.showRestoreActions,
    required this.showStatusActions,
    required this.onNavigate,
    this.onEdit,
    this.onFavoriteChanged,
    required this.onArchive,
    required this.onDelete,
    required this.onRestore,
    required this.onMoveToExecution,
  });

  @override
  State<ProjectListItemCard> createState() => _ProjectListItemCardState();
}

class _ProjectListItemCardState extends State<ProjectListItemCard> {
  bool _hovered = false;
  bool _updatingFavorite = false;

  Future<void> _toggleFavorite() async {
    final changeFavorite = widget.onFavoriteChanged;
    if (_updatingFavorite || changeFavorite == null) return;

    setState(() => _updatingFavorite = true);
    final saved = await changeFavorite(
      widget.project,
      !widget.project.isFavorite,
    );
    if (!mounted) return;
    setState(() => _updatingFavorite = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast.build(
          tone: ToastTone.error,
          content: const Text('تعذّر تحديث المفضلة. حاول مرة أخرى.'),
        ),
      );
    }
  }

  void _copy(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast.build(
          tone: ToastTone.success,
          content: Text(ArabicNumberTransformer.transform(message)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = _metaOf(
      context,
      widget.project.status,
      widget.project.lastEditAt,
      widget.project.type,
    );
    final dateProgress = _dateProgress(widget.project);
    final projectTotalPrice = widget.project.projectTotalPrice;
    final receivedProgress = projectTotalPrice > 0
        ? (widget.project.totalExpenses / projectTotalPrice).clamp(0.0, 1.0)
        : null;
    final clientName = widget.project.titledClientName;
    final title = clientName.isEmpty ? '—' : clientName;
    final nickname = widget.project.clientNickname?.trim() ?? '';
    final compact = widget.compact;
    final borderRadius = compact ? 14.0 : 18.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        scale: _hovered ? 1.012 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: AppColors.of(context).border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: Stack(
              children: [
                const Positioned.fill(child: ProjectListItemCardBaseGradient()),
                Positioned(
                  top: -70,
                  right: -55,
                  child: ProjectListItemGlowOrb(
                    color: meta.accent,
                    size: 100,
                    opacity: _hovered ? 0.34 : 0.22,
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      if (widget.enableNavigation) {
                        widget.onNavigate(widget.project);
                      }
                    },
                    borderRadius: BorderRadius.circular(borderRadius),
                    splashColor: meta.accent.withValues(alpha: 0.05),
                    child: Padding(
                      padding: compact
                          ? const EdgeInsets.fromLTRB(11, 10, 8, 9)
                          : const EdgeInsets.fromLTRB(15, 14, 11, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ProjectListItemStatusIconBox(
                                accent: meta.accent,
                                icon: meta.icon,
                                hovered: _hovered,
                                compact: compact,
                              ),
                              SizedBox(width: compact ? 8 : 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ProjectListItemPipelineLabel(
                                      accent: meta.accent,
                                      groupLabel: meta.groupLabel,
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 3 : 5),
                                    Text(
                                      ArabicNumberTransformer.transform(title),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.of(context)
                                          .bodyMedium
                                          .copyWith(
                                            color: AppColors.of(
                                              context,
                                            ).textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: compact ? 12.5 : null,
                                            height: compact ? 1.15 : null,
                                          ),
                                    ),
                                    if (nickname.isNotEmpty)
                                      Text(
                                        ArabicNumberTransformer.transform(
                                          nickname,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.of(context).caption
                                            .copyWith(
                                              color: AppColors.of(
                                                context,
                                              ).textSecondary,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              ProjectListItemCardMenu(
                                onEdit: widget.onEdit == null
                                    ? null
                                    : () => widget.onEdit?.call(widget.project),
                                onToggleFavorite:
                                    widget.project.archived ||
                                        widget.onFavoriteChanged == null
                                    ? null
                                    : _toggleFavorite,
                                isFavorite: widget.project.isFavorite,
                                updatingFavorite: _updatingFavorite,
                                onArchive:
                                    widget.showArchiveActions &&
                                        widget.onArchive != null
                                    ? () =>
                                          widget.onArchive?.call(widget.project)
                                    : null,
                                onDelete:
                                    widget.showArchiveActions &&
                                        widget.onDelete != null
                                    ? () =>
                                          widget.onDelete?.call(widget.project)
                                    : null,
                                onRestore: widget.showRestoreActions
                                    ? () =>
                                          widget.onRestore?.call(widget.project)
                                    : null,
                                onMoveToExecution:
                                    widget.showStatusActions &&
                                        widget.project.status ==
                                            ProjectStatus.pendingSignature
                                    ? () => widget.onMoveToExecution?.call(
                                        widget.project,
                                      )
                                    : null,
                                compact: compact,
                              ),
                            ],
                          ),
                          SizedBox(height: compact ? 4 : 12),
                          ProjectListItemContactRow(
                            clientName: title,
                            projectName: widget.project.name,
                            contacts: widget.project.clientContacts,
                            fallbackPhone: widget.project.clientPhone,
                            mapUrl: widget.project.googleMapLink,
                            onCopy: _copy,
                          ),
                          const Spacer(),
                          ProjectListItemProgressSection(
                            dateProgress: dateProgress,
                            receivedProgress: receivedProgress,
                            accentColor: meta.accent,
                            dateInDays: dateProgress == null
                                ? null
                                : widget.project.deliveryInDays,
                            restInCash: widget.project.restInCash,
                            compact: compact,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusMeta {
  final Color accent;
  final IconData icon;
  final String groupLabel;

  const _StatusMeta({
    required this.accent,
    required this.icon,
    required this.groupLabel,
  });
}

_StatusMeta _metaOf(
  BuildContext context,
  ProjectStatus status,
  DateTime? lastEditAt,
  ProjectType projectType,
) {
  final lastEdit = lastEditAt?.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final isStale = lastEdit != null && !today.isBefore(_staleDate(lastEdit));
  switch (status) {
    case ProjectStatus.underPricing:
      return _StatusMeta(
        accent: isStale ? Colors.red : AppColors.of(context).primary,
        icon: Icons.calculate_rounded,
        groupLabel: 'العرض',
      );
    case ProjectStatus.pendingSignature:
      return _StatusMeta(
        accent: isStale ? Colors.red : AppColors.of(context).statusOnHold,
        icon: Icons.draw_rounded,
        groupLabel: 'التعاقد',
      );
    case ProjectStatus.execution:
      return _StatusMeta(
        accent: isStale ? Colors.red : AppColors.of(context).secondary,
        icon: Icons.rocket_launch_rounded,
        groupLabel: projectType == ProjectType.design ? 'تصميم' : 'التنفيذ',
      );
    case ProjectStatus.completed:
      return _StatusMeta(
        accent: AppColors.of(context).statusCompleted,
        icon: Icons.verified_rounded,
        groupLabel: 'الإغلاق',
      );
    case ProjectStatus.draft:
      return _StatusMeta(
        accent: isStale ? Colors.red : AppColors.of(context).textMuted,
        icon: Icons.folder_rounded,
        groupLabel: 'مسودة',
      );
    default:
      return _StatusMeta(
        accent: isStale ? Colors.red : AppColors.of(context).textMuted,
        icon: Icons.folder_rounded,
        groupLabel: 'أخرى',
      );
  }
}

DateTime _staleDate(DateTime lastEdit) {
  final month = DateUtils.addMonthsToMonthDate(lastEdit, 3);
  final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
  return DateTime(month.year, month.month, lastEdit.day.clamp(1, daysInMonth));
}

double? _dateProgress(ProjectEntity project) {
  if (!project.status.canEditProjectDates ||
      !project.hasStartDate ||
      !project.hasEndDate) {
    return null;
  }

  final start = DateTime(
    project.startDate.year,
    project.startDate.month,
    project.startDate.day,
  );
  final end = DateTime(
    project.endDate.year,
    project.endDate.month,
    project.endDate.day,
  );
  if (end.isBefore(start)) return null;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final totalDays = math.max(1, end.difference(start).inDays);
  final elapsedDays = today.difference(start).inDays.clamp(0, totalDays);

  return elapsedDays / totalDays;
}

class ProjectsListCenteredLoader extends StatelessWidget {
  const ProjectsListCenteredLoader({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: CircularProgressIndicator(color: AppColors.of(context).secondary),
  );
}

class ProjectsListBottomLoader extends StatelessWidget {
  const ProjectsListBottomLoader({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.all(18),
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          color: AppColors.of(context).secondary,
        ),
      ),
    ),
  );
}

class ProjectsListNoMoreProjects extends StatelessWidget {
  const ProjectsListNoMoreProjects({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class ProjectsListLoadMoreError extends StatelessWidget {
  final VoidCallback onRetry;

  const ProjectsListLoadMoreError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: onRetry,
      child: const Text('إعادة تحميل المزيد'),
    ),
  );
}

class ProjectsListEmptyState extends StatelessWidget {
  final String message;

  const ProjectsListEmptyState({super.key, required this.message});

  @override
  Widget build(BuildContext context) =>
      Center(child: Text(ArabicNumberTransformer.transform(message)));
}

class ProjectsListEmptyFilteredState extends StatelessWidget {
  final VoidCallback onClear;

  const ProjectsListEmptyFilteredState({super.key, required this.onClear});

  @override
  Widget build(BuildContext context) => Center(
    child: OutlinedButton(
      onPressed: onClear,
      child: const Text('عرض كل المشاريع'),
    ),
  );
}

class ProjectsListErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ProjectsListErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(ArabicNumberTransformer.transform(message)),
        TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
      ],
    ),
  );
}
