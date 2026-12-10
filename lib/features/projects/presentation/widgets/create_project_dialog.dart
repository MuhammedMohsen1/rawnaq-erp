import 'package:rawnaq/core/widgets/app_toast.dart';
import 'package:rawnaq/core/utils/arabic_number_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/dialog_keyboard_actions.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/enums/project_type.dart';
import '../bloc/projects_bloc.dart';
import '../bloc/projects_event.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

/// Multi-step dialog for creating a new project
class CreateProjectDialog extends StatefulWidget {
  final ProjectType? initialType;

  const CreateProjectDialog({super.key, this.initialType});

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  int _currentStep = 0;

  // Project type selection
  late String? _selectedProjectType = widget.initialType?.apiValue;

  // Form fields
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _clientNameController = TextEditingController();
  final _clientNicknameController = TextEditingController();
  String _previousClientName = '';
  final _googleMapLinkController = TextEditingController();
  final _projectValueController = TextEditingController();
  final List<TextEditingController> _installmentAmountControllers = [
    TextEditingController(),
  ];
  final List<DateTime> _installmentDueDates = [DateTime.now()];
  final List<TextEditingController> _installmentNotesControllers = [
    TextEditingController(),
  ];
  final List<TextEditingController> _contactNameControllers = [
    TextEditingController(),
  ];
  final List<TextEditingController> _contactPhoneControllers = [
    TextEditingController(),
  ];
  final DateTime _initialInstallmentDate = DateTime.now();

  // Department selection (for now, using mock data - should be fetched from API)
  String? _selectedDepartmentId;
  final List<Map<String, String>> _allDepartments = [
    {
      'id': 'dept-1',
      'name': 'قسم التنفيذ',
      'nameEn': 'Execution',
      'type': 'EXECUTION',
    },
    {
      'id': 'dept-2',
      'name': 'قسم التصميم الداخلي',
      'nameEn': 'Interior Design',
      'type': 'DESIGN',
    },
  ];

  // Get filtered departments based on project type
  List<Map<String, String>> get _departments {
    if (_selectedProjectType == null) return [];
    return _allDepartments
        .where((dept) => dept['type'] == _selectedProjectType)
        .toList();
  }

  // No date or progress fields needed - will be set by backend

  @override
  void dispose() {
    _nameController.dispose();
    _clientNameController.dispose();
    _clientNicknameController.dispose();
    _googleMapLinkController.dispose();
    _projectValueController.dispose();
    for (final controller in _installmentAmountControllers) {
      controller.dispose();
    }
    for (final controller in _installmentNotesControllers) {
      controller.dispose();
    }
    for (final controller in _contactNameControllers) {
      controller.dispose();
    }
    for (final controller in _contactPhoneControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DialogKeyboardActions(
      onSubmit: _handleNextOrSubmit,
      onClose: () => Navigator.of(context).pop(),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          decoration: BoxDecoration(
            color: AppColors.of(context).cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.of(context).border, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              _buildHeader(),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildStepContent(),
                ),
              ),

              // Footer with navigation buttons
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.of(context).border, width: 1),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.add_circle_outline,
            color: AppColors.of(context).primary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'إنشاء مشروع جديد',
              style: AppTextStyles.of(context).h5.copyWith(
                color: AppColors.of(context).textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: AppColors.of(context).textSecondary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    if (_currentStep == 0) {
      return _buildProjectTypeSelection();
    } else if (_currentStep == 1) {
      return _buildProjectDetailsForm();
    }
    return const SizedBox.shrink();
  }

  Widget _buildProjectTypeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'اختر نوع المشروع',
          style: AppTextStyles.of(context).h6.copyWith(
            color: AppColors.of(context).textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'اختر نوع المشروع الذي تريد إنشاءه',
          style: AppTextStyles.of(
            context,
          ).bodyMedium.copyWith(color: AppColors.of(context).textSecondary),
        ),
        const SizedBox(height: 32),

        // Design Project Option
        _buildProjectTypeCard(
          title: 'مشروع تصميم',
          subtitle: 'مشاريع التصميم الداخلي',
          icon: Icons.palette_outlined,
          type: 'DESIGN',
          color: const Color(0xFF3B82F6),
        ),
        const SizedBox(height: 16),

        // Execution Project Option
        _buildProjectTypeCard(
          title: 'مشروع تنفيذ',
          subtitle: 'مشاريع التنفيذ والبناء',
          icon: Icons.build_outlined,
          type: 'EXECUTION',
          color: const Color(0xFF22C55E),
        ),
      ],
    );
  }

  Widget _buildProjectTypeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required String type,
    required Color color,
  }) {
    final isSelected = _selectedProjectType == type;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedProjectType = type;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.1)
              : AppColors.of(context).surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : AppColors.of(context).border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ArabicNumberTransformer.transform(title),
                    style: AppTextStyles.of(context).bodyLarge.copyWith(
                      color: AppColors.of(context).textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ArabicNumberTransformer.transform(subtitle),
                    style: AppTextStyles.of(context).bodySmall.copyWith(
                      color: AppColors.of(context).textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected) Icon(Icons.check_circle, color: color, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectDetailsForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'معلومات المشروع',
            style: AppTextStyles.of(context).h6.copyWith(
              color: AppColors.of(context).textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // Project Name
          _buildTextField(
            controller: _nameController,
            label: 'اسم المشروع *',
            hint: 'أدخل اسم المشروع',
            icon: Icons.folder_outlined,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'اسم المشروع مطلوب';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Department is auto-selected based on project type (read-only display)
          _buildDepartmentDisplay(),
          const SizedBox(height: 16),

          const SizedBox(height: 24),

          // Client Information Section
          Text(
            'معلومات العميل',
            style: AppTextStyles.of(context).bodyLarge.copyWith(
              color: AppColors.of(context).textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _clientNameController,
            label: 'اسم العميل',
            hint: 'أدخل اسم العميل (اختياري)',
            icon: Icons.person_outline,
            onChanged: _syncPrimaryContactName,
          ),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _clientNicknameController,
            label: 'لقب العميل (اختياري)',
            hint: 'مثال: أم علي',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 16),

          _buildContactsFields(),
          const SizedBox(height: 16),

          _buildTextField(
            controller: _googleMapLinkController,
            label: 'رابط خرائط جوجل',
            hint: 'رابط الموقع على خرائط جوجل (اختياري)',
            icon: Icons.map_outlined,
            keyboardType: TextInputType.url,
          ),
          if (_selectedProjectType == 'DESIGN') ...[
            const SizedBox(height: 24),
            Text(
              'البيانات المالية لمشروع التصميم',
              style: AppTextStyles.of(context).bodyLarge.copyWith(
                color: AppColors.of(context).textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _projectValueController,
              label: 'قيمة المشروع *',
              hint: 'أدخل القيمة الإجمالية',
              icon: Icons.payments_outlined,
              keyboardType: TextInputType.number,
              validator: _validatePositiveNumber,
            ),
            const SizedBox(height: 16),
            _buildInstallmentFields(),
          ],
        ],
      ),
    );
  }

  Widget _buildContactsFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'أرقام الهاتف',
                style: AppTextStyles.of(context).bodyMedium.copyWith(
                  color: AppColors.of(context).textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _contactNameControllers.add(TextEditingController());
                  _contactPhoneControllers.add(TextEditingController());
                });
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة رقم'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _contactPhoneControllers.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _contactNameControllers[i],
                  label: 'الاسم',
                  hint: 'مثال: العميل',
                  icon: Icons.badge_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _contactPhoneControllers[i],
                  label: 'رقم الهاتف',
                  hint: 'رقم الهاتف',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
              ),
              if (_contactPhoneControllers.length > 1) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _contactNameControllers.removeAt(i).dispose();
                      _contactPhoneControllers.removeAt(i).dispose();
                    });
                  },
                  icon: const Icon(Icons.delete_outline),
                  color: AppColors.of(context).error,
                ),
              ],
            ],
          ),
          if (i < _contactPhoneControllers.length - 1)
            const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildInstallmentFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'دفعات المشروع',
                style: AppTextStyles.of(context).bodyMedium.copyWith(
                  color: AppColors.of(context).textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _installmentAmountControllers.add(TextEditingController());
                  _installmentNotesControllers.add(TextEditingController());
                  _installmentDueDates.add(
                    DateTime(
                      _initialInstallmentDate.year,
                      _initialInstallmentDate.month +
                          _installmentDueDates.length,
                      _initialInstallmentDate.day,
                    ),
                  );
                });
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة دفعة'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _installmentAmountControllers.length; i++) ...[
          Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _installmentAmountControllers[i],
                      label: 'قيمة الدفعة ${i + 1} *',
                      hint: 'أدخل قيمة الدفعة',
                      icon: Icons.payments_outlined,
                      keyboardType: TextInputType.number,
                      validator: _validatePositiveNumber,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDatePicker(
                      label: 'تاريخ الاستحقاق',
                      date: _installmentDueDates[i],
                      onDateSelected: (date) {
                        setState(() => _installmentDueDates[i] = date);
                      },
                    ),
                  ),
                  if (_installmentAmountControllers.length > 1) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _installmentAmountControllers.removeAt(i).dispose();
                          _installmentNotesControllers.removeAt(i).dispose();
                          _installmentDueDates.removeAt(i);
                        });
                      },
                      icon: const Icon(Icons.delete_outline),
                      color: AppColors.of(context).error,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _installmentNotesControllers[i],
                label: 'ملاحظات الدفعة ${i + 1}',
                hint: 'أدخل ملاحظات هذه الدفعة',
                icon: Icons.sticky_note_2_outlined,
                maxLines: 2,
              ),
            ],
          ),
          if (i < _installmentAmountControllers.length - 1)
            const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ArabicNumberTransformer.transform(label),
          style: AppTextStyles.of(context).bodyMedium.copyWith(
            color: AppColors.of(context).textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          inputFormatters: const [ArabicNumberInputFormatter()],
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          onChanged: onChanged,
          style: AppTextStyles.of(
            context,
          ).bodyMedium.copyWith(color: AppColors.of(context).textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.of(
              context,
            ).bodyMedium.copyWith(color: AppColors.of(context).textMuted),
            prefixIcon: Icon(
              icon,
              color: AppColors.of(context).textSecondary,
              size: 20,
            ),
            filled: true,
            fillColor: AppColors.of(context).inputBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.of(context).inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.of(context).inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: AppColors.of(context).inputFocusBorder,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: AppColors.of(context).error,
                width: 1,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: AppColors.of(context).error,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDepartmentDisplay() {
    final department = _departments.isNotEmpty ? _departments.first : null;
    final departmentName = department?['name'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'القسم',
          style: AppTextStyles.of(context).bodyMedium.copyWith(
            color: AppColors.of(context).textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.of(context).inputBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.of(context).inputBorder),
          ),
          child: Row(
            children: [
              Icon(
                Icons.business_outlined,
                color: AppColors.of(context).textSecondary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ArabicNumberTransformer.transform(departmentName),
                  style: AppTextStyles.of(context).bodyMedium.copyWith(
                    color: AppColors.of(context).textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDatePicker({
    required String label,
    required DateTime date,
    required ValueChanged<DateTime> onDateSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ArabicNumberTransformer.transform(label),
          style: AppTextStyles.of(context).bodyMedium.copyWith(
            color: AppColors.of(context).textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final selectedDate = await showDatePicker(
              context: context,
              initialDate: date,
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
            if (selectedDate != null) {
              onDateSelected(selectedDate);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.of(context).inputBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.of(context).inputBorder),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  color: AppColors.of(context).textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    ArabicNumberTransformer.transform(
                      '${date.year}/${date.month}/${date.day}',
                    ),
                    style: AppTextStyles.of(context).bodyMedium.copyWith(
                      color: AppColors.of(context).textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down,
                  color: AppColors.of(context).textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.of(context).border, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button (only show if not on first step)
          if (_currentStep > 0)
            TextButton(
              onPressed: () {
                setState(() {
                  _currentStep--;
                });
              },
              child: const Text('رجوع'),
            )
          else
            const SizedBox.shrink(),

          // Next/Submit button
          ElevatedButton(
            onPressed: _handleNextOrSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.of(context).primary,
              foregroundColor: AppColors.of(context).scaffoldBackground,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              ArabicNumberTransformer.transform(
                _currentStep == 0 ? 'التالي' : 'إنشاء المشروع',
              ),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _handleNextOrSubmit() {
    if (_currentStep == 0) {
      // Validate project type selection
      if (_selectedProjectType == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppToast.build(
            tone: ToastTone.error,

            content: Text('يرجى اختيار نوع المشروع'),
          ),
        );
        return;
      }

      // Move to next step and auto-select the matching department
      setState(() {
        _currentStep = 1;
        // Auto-select the department that matches the project type
        final matchingDept = _departments.isNotEmpty
            ? _departments.first
            : null;
        if (matchingDept != null) {
          _selectedDepartmentId = matchingDept['id'];
        }
      });
    } else {
      // Validate and submit form
      if (!_formKey.currentState!.validate()) {
        return;
      }

      // Department is auto-selected, but verify it's set
      if (_selectedDepartmentId == null || _departments.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppToast.build(
            tone: ToastTone.error,

            content: Text('خطأ في تحديد القسم'),
          ),
        );
        return;
      }

      final contacts = _collectContacts();
      final projectValue =
          double.tryParse(_projectValueController.text.trim()) ?? 0;
      final installments = _selectedProjectType == 'DESIGN'
          ? _collectInstallments()
          : const <ProjectInstallment>[];
      if (_selectedProjectType == 'DESIGN') {
        final paymentsTotal = installments.fold<double>(
          0,
          (sum, installment) => sum + installment.amount,
        );
        if ((paymentsTotal - projectValue).abs() > 0.01) {
          ScaffoldMessenger.of(context).showSnackBar(
            AppToast.build(
              tone: ToastTone.error,

              content: Text('إجمالي الدفعات يجب أن يساوي قيمة المشروع'),
            ),
          );
          return;
        }
      }

      context.read<ProjectsBloc>().add(
        CreateProjectWithData(
          name: _nameController.text.trim(),
          type: _selectedProjectType ?? 'EXECUTION',
          primaryDepartmentId: _selectedDepartmentId ?? '',
          clientName: _clientNameController.text.trim().isEmpty
              ? null
              : _clientNameController.text.trim(),
          clientNickname: _clientNicknameController.text.trim(),
          clientPhone: contacts.isEmpty ? null : contacts.first.phone,
          clientContacts: contacts,
          clientEmail: null, // Email not needed
          googleMapLink: _googleMapLinkController.text.trim().isEmpty
              ? null
              : _googleMapLinkController.text.trim(),
          deadline: null, // Deadline not needed
          progress: 0, // Progress starts at 0
          projectValue: projectValue,
          installments: installments,
        ),
      );

      // Close dialog
      Navigator.of(context).pop();
    }
  }

  void _syncPrimaryContactName(String value) {
    final contactName = _contactNameControllers.first;
    final name = contactName.text.trim();
    if (name.isEmpty || name == _previousClientName) {
      contactName.text = value;
    }
    _previousClientName = value.trim();
  }

  List<ProjectPhoneContact> _collectContacts() {
    final contacts = <ProjectPhoneContact>[];

    for (var i = 0; i < _contactPhoneControllers.length; i++) {
      final name = _contactNameControllers[i].text.trim();
      final phone = _contactPhoneControllers[i].text.trim();
      if (phone.isEmpty &&
          (name.isEmpty || (i == 0 && name == _previousClientName))) {
        continue;
      }

      contacts.add(
        ProjectPhoneContact(
          name: name.isEmpty ? 'بدون اسم' : name,
          phone: phone,
        ),
      );
    }

    return contacts;
  }

  String? _validatePositiveNumber(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || number <= 0 ? 'أدخل قيمة صحيحة أكبر من صفر' : null;
  }

  List<ProjectInstallment> _collectInstallments() {
    return List.generate(_installmentAmountControllers.length, (index) {
      return ProjectInstallment(
        id: 'installment-${index + 1}',
        amount:
            double.tryParse(_installmentAmountControllers[index].text.trim()) ??
            0,
        dueDate: _installmentDueDates[index],
        notes: _installmentNotesControllers[index].text.trim().isEmpty
            ? null
            : _installmentNotesControllers[index].text.trim(),
      );
    });
  }
}
