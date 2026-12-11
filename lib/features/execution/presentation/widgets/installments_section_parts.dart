import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../data/models/execution_models.dart';
import 'transaction_attachments.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

class InstallmentsSectionHeader extends StatelessWidget {
  final bool isAdminOrManager;
  final double totalPrice;
  final double totalCost;
  final double totalProfit;
  final double? profitPercentage;
  final String costLabel;
  final VoidCallback? onOpenDialog;

  const InstallmentsSectionHeader({
    super.key,
    required this.isAdminOrManager,
    required this.totalPrice,
    required this.totalCost,
    required this.totalProfit,
    this.profitPercentage,
    this.costLabel = 'إجمالي التكلفة',
    this.onOpenDialog,
  });

  @override
  Widget build(BuildContext context) {
    final profitPercentage = this.profitPercentage;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'جدول الدفعات',
                style: AppTextStyles.of(
                  context,
                ).h3.copyWith(fontWeight: FontWeight.bold),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onOpenDialog != null)
                    IconButton(
                      onPressed: onOpenDialog,
                      icon: const Icon(Icons.open_in_new),
                      tooltip: 'فتح جدول الدفعات',
                    ),
                  if (isAdminOrManager && profitPercentage != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.of(
                          context,
                        ).success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'الربح: ${profitPercentage.toStringAsFixed(1)}%',
                        style: AppTextStyles.of(context).bodySmall.copyWith(
                          color: AppColors.of(context).success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (isAdminOrManager) ...[
                InstallmentsSummaryItem(
                  label: 'إجمالي السعر',
                  value: totalPrice,
                  color: AppColors.of(context).primary,
                ),
                const SizedBox(width: 32),
              ],
              InstallmentsSummaryItem(
                label: costLabel,
                value: totalCost,
                color: AppColors.of(context).textPrimary,
              ),
              if (isAdminOrManager) ...[
                const SizedBox(width: 32),
                InstallmentsSummaryItem(
                  label: 'الربح',
                  value: totalProfit,
                  color: AppColors.of(context).success,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class InstallmentsSummaryItem extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const InstallmentsSummaryItem({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ArabicNumberTransformer.transform(label),
          style: AppTextStyles.of(
            context,
          ).bodySmall.copyWith(color: AppColors.of(context).textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          '${value.toStringAsFixed(3)} د.ك',
          style: AppTextStyles.of(
            context,
          ).h4.copyWith(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class InstallmentsSectionTable extends StatelessWidget {
  final List<PaymentPhaseModel> paymentSchedule;
  final bool isAdminOrManager;
  final bool isReadOnly;
  final Function(int phaseIndex, String? requestId, bool currentlyCollected)?
  onToggleCollected;
  final void Function(PaymentPhaseModel phase)? onRequestPaymentPhase;

  const InstallmentsSectionTable({
    super.key,
    required this.paymentSchedule,
    required this.isAdminOrManager,
    this.isReadOnly = false,
    required this.onToggleCollected,
    this.onRequestPaymentPhase,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Table(
        columnWidths: isAdminOrManager
            ? {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1.5),
                3: FlexColumnWidth(1.5),
                4: FlexColumnWidth(1.3),
                5: FlexColumnWidth(1),
                if (!isReadOnly) 6: FlexColumnWidth(1),
              }
            : {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1.5),
                3: FlexColumnWidth(1.5),
                4: FlexColumnWidth(1),
                if (!isReadOnly) 5: FlexColumnWidth(1),
              },
        children: [
          InstallmentsTableHeader(
            isAdminOrManager: isAdminOrManager,
            isReadOnly: isReadOnly,
          ).toTableRow(context),
          ...paymentSchedule.map(
            (phase) => InstallmentsTableRow(
              phase: phase,
              isAdminOrManager: isAdminOrManager,
              isReadOnly: isReadOnly,
              onToggleCollected: onToggleCollected,
              onRequestPaymentPhase: onRequestPaymentPhase,
            ).toTableRow(context),
          ),
        ],
      ),
    );
  }
}

class InstallmentsTableHeader {
  final bool isAdminOrManager;
  final bool isReadOnly;

  const InstallmentsTableHeader({
    required this.isAdminOrManager,
    this.isReadOnly = false,
  });

  TableRow toTableRow(BuildContext context) {
    final headers = isAdminOrManager
        ? [
            'بند',
            'النسبة',
            'السعر',
            'التكلفة',
            'الحالة',
            'التقاط',
            if (!isReadOnly) 'إجراء',
          ]
        : [
            'بند',
            'النسبة',
            'التكلفة',
            'الحالة',
            'التقاط',
            if (!isReadOnly) 'إجراء',
          ];

    return TableRow(
      decoration: BoxDecoration(
        color: AppColors.of(context).background,
        borderRadius: BorderRadius.circular(8),
      ),
      children: headers
          .map(
            (header) => Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                ArabicNumberTransformer.transform(header),
                style: AppTextStyles.of(context).bodySmall.copyWith(
                  color: AppColors.of(context).textSecondary,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
          .toList(),
    );
  }
}

class InstallmentsTableRow {
  final PaymentPhaseModel phase;
  final bool isAdminOrManager;
  final bool isReadOnly;
  final Function(int phaseIndex, String? requestId, bool currentlyCollected)?
  onToggleCollected;
  final void Function(PaymentPhaseModel phase)? onRequestPaymentPhase;

  const InstallmentsTableRow({
    required this.phase,
    required this.isAdminOrManager,
    this.isReadOnly = false,
    required this.onToggleCollected,
    this.onRequestPaymentPhase,
  });

  TableRow toTableRow(BuildContext context) {
    final displayNotes = (phase.notes?.trim().isNotEmpty ?? false)
        ? phase.notes!.trim()
        : '-';
    final statusWidget = InstallmentStatusBadge(phase: phase);
    final attachmentsWidget = phase.attachments.isEmpty
        ? Text(
            '-',
            style: TextStyle(color: AppColors.of(context).textSecondary),
          )
        : TransactionAttachments(attachments: phase.attachments, compact: true);

    final cells = isAdminOrManager
        ? [
            InstallmentsTableCell(
              child: Text(
                ArabicNumberTransformer.transform(displayNotes),
                style: AppTextStyles.of(
                  context,
                ).bodyMedium.copyWith(fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ),
            InstallmentsTableCell(
              child: Text(
                '${phase.percentage.toStringAsFixed(0)}%',
                style: AppTextStyles.of(context).bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            InstallmentsTableCell(
              child: Text(
                '${phase.originalAmount.toStringAsFixed(3)} د.ك',
                style: AppTextStyles.of(context).bodyMedium.copyWith(
                  color: AppColors.of(context).primary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            InstallmentsTableCell(
              child: Text(
                '${phase.costAmount.toStringAsFixed(3)} د.ك',
                style: AppTextStyles.of(context).bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const InstallmentsTableCell(child: Center(child: SizedBox())),
          ]
        : [
            InstallmentsTableCell(
              child: Text(
                ArabicNumberTransformer.transform(displayNotes),
                style: AppTextStyles.of(
                  context,
                ).bodyMedium.copyWith(fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ),
            InstallmentsTableCell(
              child: Text(
                '${phase.percentage.toStringAsFixed(0)}%',
                style: AppTextStyles.of(context).bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            InstallmentsTableCell(
              child: Text(
                '${phase.costAmount.toStringAsFixed(3)} د.ك',
                style: AppTextStyles.of(context).bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            InstallmentsTableCell(child: Center(child: statusWidget)),
            InstallmentsTableCell(child: Center(child: attachmentsWidget)),
            if (!isReadOnly)
              InstallmentsTableCell(
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: InstallmentActionButton(
                    phase: phase,
                    isAdminOrManager: isAdminOrManager,
                    onToggleCollected: onToggleCollected,
                    onRequestPaymentPhase: onRequestPaymentPhase,
                  ),
                ),
              ),
          ];

    final rowCells = isAdminOrManager
        ? [
            cells[0],
            cells[1],
            cells[2],
            cells[3],
            InstallmentsTableCell(child: Center(child: statusWidget)),
            InstallmentsTableCell(child: Center(child: attachmentsWidget)),
            if (!isReadOnly)
              InstallmentsTableCell(
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: InstallmentActionButton(
                    phase: phase,
                    isAdminOrManager: isAdminOrManager,
                    onToggleCollected: onToggleCollected,
                    onRequestPaymentPhase: onRequestPaymentPhase,
                  ),
                ),
              ),
          ]
        : cells;

    return TableRow(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.of(context).border.withValues(alpha: 0.5),
          ),
        ),
      ),
      children: rowCells,
    );
  }
}

class InstallmentsTableCell extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const InstallmentsTableCell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) => Padding(padding: padding, child: child);
}

class InstallmentStatusBadge extends StatelessWidget {
  final PaymentPhaseModel phase;

  const InstallmentStatusBadge({super.key, required this.phase});

  @override
  Widget build(BuildContext context) {
    String statusText;
    Color backgroundColor;
    Color textColor;
    IconData icon;

    if (phase.isCollected) {
      statusText = 'تم التحصيل';
      backgroundColor = AppColors.of(context).success.withValues(alpha: 0.1);
      textColor = AppColors.of(context).success;
      icon = Icons.check_circle;
    } else if (phase.isApproved) {
      statusText = 'معتمد';
      backgroundColor = AppColors.of(context).info.withValues(alpha: 0.1);
      textColor = AppColors.of(context).info;
      icon = Icons.verified;
    } else if (phase.isRequested) {
      statusText = 'قيد الانتظار';
      backgroundColor = AppColors.of(context).warning.withValues(alpha: 0.1);
      textColor = AppColors.of(context).warning;
      icon = Icons.hourglass_empty;
    } else {
      statusText = 'متاح';
      backgroundColor = AppColors.of(
        context,
      ).textSecondary.withValues(alpha: 0.1);
      textColor = AppColors.of(context).textSecondary;
      icon = Icons.radio_button_unchecked;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            ArabicNumberTransformer.transform(statusText),
            style: AppTextStyles.of(
              context,
            ).bodySmall.copyWith(color: textColor, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class InstallmentActionButton extends StatelessWidget {
  final PaymentPhaseModel phase;
  final bool isAdminOrManager;
  final Function(int phaseIndex, String? requestId, bool currentlyCollected)?
  onToggleCollected;
  final void Function(PaymentPhaseModel phase)? onRequestPaymentPhase;

  const InstallmentActionButton({
    super.key,
    required this.phase,
    required this.isAdminOrManager,
    required this.onToggleCollected,
    this.onRequestPaymentPhase,
  });

  @override
  Widget build(BuildContext context) {
    if (!isAdminOrManager) {
      if (phase.isRequested || phase.isApproved) {
        return SizedBox(
          height: 36,
          child: Center(
            child: Text(
              '-',
              style: TextStyle(color: AppColors.of(context).textSecondary),
            ),
          ),
        );
      }
      return SizedBox(
        height: 36,
        child: TextButton.icon(
          onPressed: onRequestPaymentPhase == null
              ? null
              : () => onRequestPaymentPhase!(phase),
          icon: const Icon(Icons.upload_file_outlined, size: 15),
          label: const Text('طلب'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            backgroundColor: AppColors.of(
              context,
            ).primary.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      );
    }
    if (!phase.isApproved || !phase.isCollected) {
      return SizedBox(
        height: 36,
        child: TextButton.icon(
          onPressed: onRequestPaymentPhase == null
              ? null
              : () => onRequestPaymentPhase!(phase),
          icon: const Icon(Icons.payments_outlined, size: 15),
          label: const Text('دفع'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            backgroundColor: AppColors.of(
              context,
            ).success.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      );
    }

    final isCollected = phase.isCollected;

    return SizedBox(
      height: 36,
      child: TextButton(
        onPressed: () {
          if (onToggleCollected != null) {
            onToggleCollected!(phase.index, phase.requestId, isCollected);
          }
        },
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          backgroundColor: isCollected
              ? AppColors.of(context).warning.withValues(alpha: 0.1)
              : AppColors.of(context).success.withValues(alpha: 0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(
          ArabicNumberTransformer.transform(isCollected ? 'إلغاء' : 'تحصيل'),
          style: AppTextStyles.of(context).bodySmall.copyWith(
            color: isCollected
                ? AppColors.of(context).warning
                : AppColors.of(context).success,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
