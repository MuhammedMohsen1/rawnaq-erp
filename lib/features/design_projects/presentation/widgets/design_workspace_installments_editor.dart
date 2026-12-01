import 'package:rawnaq/core/network/workspace_files.dart';
import 'package:rawnaq/core/utils/arabic_number_input_formatter.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../projects/domain/entities/project_entity.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

class DesignWorkspaceInstallmentsEditorDialog extends StatefulWidget {
  final List<ProjectInstallment> initialInstallments;
  final String title;
  final String description;
  final String confirmLabel;
  final Future<void> Function(ProjectInstallment installment)? onUploadCapture;

  const DesignWorkspaceInstallmentsEditorDialog({
    super.key,
    required this.initialInstallments,
    this.title = 'تعديل الدفعات',
    this.description = 'يمكنك إضافة أو تعديل أو حذف أي دفعة.',
    this.confirmLabel = 'حفظ التعديلات',
    this.onUploadCapture,
  });

  @override
  State<DesignWorkspaceInstallmentsEditorDialog> createState() =>
      _DesignWorkspaceInstallmentsEditorDialogState();
}

class _InstallmentDraft {
  final String id;
  final TextEditingController amountController;
  final TextEditingController notesController;
  DateTime dueDate;
  bool isPaid;
  final List<ProjectInstallmentCapture> captures;

  _InstallmentDraft({
    required this.id,
    required this.amountController,
    required this.notesController,
    required this.dueDate,
    required this.isPaid,
    required this.captures,
  });

  factory _InstallmentDraft.fromInstallment(ProjectInstallment installment) {
    return _InstallmentDraft(
      id: installment.id,
      amountController: TextEditingController(
        text: installment.amount.toStringAsFixed(2),
      ),
      notesController: TextEditingController(text: installment.notes ?? ''),
      dueDate: installment.dueDate,
      isPaid: installment.isPaid,
      captures: installment.captures,
    );
  }

  factory _InstallmentDraft.empty(int index) {
    return _InstallmentDraft(
      id: 'installment-${DateTime.now().microsecondsSinceEpoch}-$index',
      amountController: TextEditingController(),
      notesController: TextEditingController(),
      dueDate: DateTime.now().add(Duration(days: index * 30)),
      isPaid: false,
      captures: const [],
    );
  }

  void dispose() {
    amountController.dispose();
    notesController.dispose();
  }
}

class _DesignWorkspaceInstallmentsEditorDialogState
    extends State<DesignWorkspaceInstallmentsEditorDialog> {
  final List<_InstallmentDraft> _drafts = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _drafts.addAll(
      widget.initialInstallments.map(_InstallmentDraft.fromInstallment),
    );
  }

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addDraft() {
    setState(() {
      _drafts.add(_InstallmentDraft.empty(_drafts.length));
      _errorMessage = null;
    });
  }

  void _removeDraft(int index) {
    setState(() {
      _drafts.removeAt(index).dispose();
      _errorMessage = null;
    });
  }

  Future<void> _pickDate(int index) async {
    final current = _drafts[index].dueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppColors.of(context).primary,
              onPrimary: AppColors.of(context).scaffoldBackground,
              surface: AppColors.of(context).cardBackground,
              onSurface: AppColors.of(context).textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _drafts[index].dueDate = picked;
        _errorMessage = null;
      });
    }
  }

  List<ProjectInstallment>? _buildInstallments() {
    final result = <ProjectInstallment>[];
    for (final draft in _drafts) {
      final amount = double.tryParse(draft.amountController.text.trim());
      if (amount == null || amount <= 0) {
        setState(() {
          _errorMessage = 'أدخل قيمة صحيحة لكل دفعة قبل الحفظ';
        });
        return null;
      }
      result.add(
        ProjectInstallment(
          id: draft.id,
          amount: amount,
          dueDate: draft.dueDate,
          isPaid: draft.isPaid,
          notes: draft.notesController.text.trim().isEmpty
              ? null
              : draft.notesController.text.trim(),
          captures: draft.captures,
        ),
      );
    }
    return result;
  }

  void _save() {
    final installments = _buildInstallments();
    if (installments == null) return;
    Navigator.of(context).pop(installments);
  }

  @override
  Widget build(BuildContext context) {
    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: AppColors.of(context).secondary,
      foregroundColor: AppColors.white,
      disabledBackgroundColor: AppColors.of(
        context,
      ).secondary.withValues(alpha: 0.45),
      disabledForegroundColor: AppColors.white.withValues(alpha: 0.7),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    return Dialog(
      backgroundColor: AppColors.of(context).cardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: SizedBox(
        width: 760,
        height: 640,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ArabicNumberTransformer.transform(widget.title),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ArabicNumberTransformer.transform(widget.description),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'إغلاق',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _drafts.isEmpty
                    ? Center(
                        child: Text(
                          'لا توجد دفعات حالياً. اضغط إضافة دفعة لإنشاء واحدة.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: _drafts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final draft = _drafts[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.of(
                                context,
                              ).surfaceColor.withValues(alpha: 0.58),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.of(context).border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        ArabicNumberTransformer.transform(
                                          'الدفعة ${index + 1}',
                                        ),
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _drafts.length > 1
                                          ? () => _removeDraft(index)
                                          : null,
                                      icon: const Icon(Icons.delete_outline),
                                      color: AppColors.of(context).error,
                                      tooltip: 'حذف الدفعة',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  inputFormatters: const [
                                    ArabicNumberInputFormatter(),
                                  ],
                                  controller: draft.notesController,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'ملاحظات الدفعة',
                                    hintText: 'أدخل ملاحظات هذه الدفعة',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: TextField(
                                        inputFormatters: const [
                                          ArabicNumberInputFormatter(),
                                        ],
                                        controller: draft.amountController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'قيمة الدفعة',
                                          suffixText: 'د.ك',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: InkWell(
                                        onTap: () => _pickDate(index),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.of(
                                              context,
                                            ).inputBackground,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: AppColors.of(
                                                context,
                                              ).border,
                                            ),
                                          ),
                                          child: Text(
                                            ArabicNumberTransformer.transform(
                                              'تاريخ الاستحقاق: ${draft.dueDate.toLocal().toString().split(' ').first}',
                                            ),
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Checkbox(
                                      value: draft.isPaid,
                                      onChanged: (value) {
                                        setState(() {
                                          draft.isPaid = value ?? false;
                                          _errorMessage = null;
                                        });
                                      },
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'تم التحصيل',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                                if (draft.captures.isNotEmpty ||
                                    widget.onUploadCapture != null) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      ...draft.captures.map(
                                        (capture) => _InstallmentCaptureChip(
                                          capture: capture,
                                        ),
                                      ),
                                      if (widget.onUploadCapture != null)
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _uploadCapture(draft),
                                          icon: const Icon(
                                            Icons.upload_file_outlined,
                                            size: 18,
                                          ),
                                          label: const Text('رفع إيصال'),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  ArabicNumberTransformer.transform(_errorMessage!),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.of(context).error,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _addDraft,
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('إضافة دفعة'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.of(context).textSecondary,
                    ),
                    child: const Text('إلغاء'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _save,
                    style: buttonStyle,
                    child: Text(
                      ArabicNumberTransformer.transform(widget.confirmLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadCapture(_InstallmentDraft draft) async {
    final amount = double.tryParse(draft.amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() {
        _errorMessage = 'أدخل قيمة الدفعة قبل رفع الإيصال';
      });
      return;
    }
    await widget.onUploadCapture?.call(
      ProjectInstallment(
        id: draft.id,
        amount: amount,
        dueDate: draft.dueDate,
        isPaid: draft.isPaid,
        notes: draft.notesController.text.trim().isEmpty
            ? null
            : draft.notesController.text.trim(),
        captures: draft.captures,
      ),
    );
  }
}

class _InstallmentCaptureChip extends StatelessWidget {
  final ProjectInstallmentCapture capture;

  const _InstallmentCaptureChip({required this.capture});

  @override
  Widget build(BuildContext context) {
    final label = capture.fileName.trim().isEmpty
        ? 'إيصال'
        : capture.fileName.trim();
    return ActionChip(
      avatar: const Icon(Icons.receipt_long_outlined, size: 16),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: Text(
          ArabicNumberTransformer.transform(label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      onPressed: () => _preview(context),
    );
  }

  void _preview(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.of(context).cardBackground,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900, maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 12),
                  const Icon(Icons.receipt_long_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ArabicNumberTransformer.transform(capture.fileName),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'إغلاق',
                  ),
                ],
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Image.network(
                    capture.url,
                    headers: WorkspaceFiles.headers(capture.url),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(
                          width: 420,
                          height: 220,
                          child: Center(child: Text('تعذر عرض الإيصال')),
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
