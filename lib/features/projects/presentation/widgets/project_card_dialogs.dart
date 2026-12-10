import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';
import 'package:rawnaq/core/widgets/app_toast.dart';

import '../../../../core/routing/app_router.dart';
import '../../../contracts/data/datasources/contracts_api_datasource.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/enums/project_type.dart';
import 'edit_project_dialog.dart';
import 'projects_confirm_action_dialog.dart';

class ProjectCardDialogs {
  static void edit(
    BuildContext context,
    ProjectEntity project, {
    required ValueChanged<ProjectEntity> onSave,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => EditProjectDialog(project: project, onSave: onSave),
    );
  }

  static void archive(
    BuildContext context,
    ProjectEntity project, {
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => ProjectsConfirmActionDialog(
        icon: Icons.archive_outlined,
        iconColor: Colors.orange,
        title: 'تأكيد أرشفة المشروع',
        message:
            'هل تريد أرشفة "${project.name}"؟ سيتم إخفاؤه من القوائم النشطة ويمكن استعادته لاحقًا.',
        confirmLabel: 'أرشفة المشروع',
        onConfirm: onConfirm,
      ),
    );
  }

  static void delete(
    BuildContext context,
    ProjectEntity project, {
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => ProjectsConfirmActionDialog(
        icon: Icons.delete_outline_rounded,
        iconColor: Colors.red,
        title: 'تأكيد حذف المشروع',
        message:
            'هل تريد حذف "${project.name}"؟ سيتم نقله إلى المحذوفات وإخفاء المشروع والتسعير المرتبط به من القوائم النشطة.',
        confirmLabel: 'حذف المشروع',
        onConfirm: onConfirm,
      ),
    );
  }

  static void moveToExecution(
    BuildContext context,
    ProjectEntity project, {
    required VoidCallback onChanged,
  }) {
    showDialog(
      context: context,
      builder: (_) {
        return ProjectsConfirmActionDialog(
          icon: Icons.play_circle_outline_rounded,
          iconColor: Colors.green,
          title: 'بدء التنفيذ',
          message: 'هل تريد نقل "${project.name}" إلى مرحلة التنفيذ؟',
          confirmLabel: 'بدء التنفيذ',
          onConfirm: () {
            _confirmPendingSignatureProject(context, project, onChanged);
          },
        );
      },
    );
  }

  static Future<void> _confirmPendingSignatureProject(
    BuildContext context,
    ProjectEntity project,
    VoidCallback onChanged,
  ) async {
    try {
      if (project.type == ProjectType.design) {
        if (!context.mounted) return;
        context.push(AppRoutes.projectDetails(project.id));
        return;
      }

      if (project.status == ProjectStatus.pendingSignature) {
        if (!context.mounted) return;
        context.push(AppRoutes.pricing(project.id, readOnly: project.archived));
        return;
      }

      await ContractsApiDataSource().confirmContract(project.id);

      if (!context.mounted) return;

      onChanged();
      context.push(
        project.type == ProjectType.design
            ? AppRoutes.projectDetails(project.id)
            : AppRoutes.execution(project.id),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        AppToast.build(
          tone: ToastTone.success,
          content: Text('تم نقل المشروع إلى مرحلة التنفيذ بنجاح.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        AppToast.build(
          tone: ToastTone.error,
          content: Text(
            ArabicNumberTransformer.transform(
              'فشل نقل المشروع إلى التنفيذ: $e',
            ),
          ),
        ),
      );
    }
  }
}
