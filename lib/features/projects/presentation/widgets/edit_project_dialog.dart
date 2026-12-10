import 'package:rawnaq/core/utils/arabic_number_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/dialog_keyboard_actions.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/enums/project_status.dart';
import '../bloc/projects_bloc.dart';
import '../bloc/projects_event.dart';
import '../bloc/projects_state.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

/// Dialog for editing an existing project
class EditProjectDialog extends StatefulWidget {
  final ProjectEntity project;

  const EditProjectDialog({super.key, required this.project});

  @override
  State<EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<EditProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  late bool _isFavorite = widget.project.isFavorite;
  bool _savingFavorite = false;
  bool _favoriteSaveFailed = false;
  final _nameController = TextEditingController();
  final _clientNameController = TextEditingController();
  final _clientNicknameController = TextEditingController();
  String _previousClientName = '';
  final _googleMapLinkController = TextEditingController();
  final _projectValueController = TextEditingController();
  final List<TextEditingController> _contactNameControllers = [];
  final List<TextEditingController> _contactPhoneControllers = [];

  // Dates
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    // Pre-fill form with existing project data
    _nameController.text = widget.project.name;
    _clientNameController.text = widget.project.clientName ?? '';
    _clientNicknameController.text = widget.project.clientNickname ?? '';
    _previousClientName = _clientNameController.text.trim();
    _googleMapLinkController.text = widget.project.googleMapLink ?? '';
    if (widget.project.type.name.toUpperCase() == 'DESIGN') {
      _projectValueController.text = widget.project.totalPrice.toStringAsFixed(
        3,
      );
    }
    final contacts = widget.project.clientContacts.isNotEmpty
        ? widget.project.clientContacts
        : [
            if ((widget.project.clientPhone ?? '').trim().isNotEmpty)
              ProjectPhoneContact(
                name: _clientNameController.text,
                phone: widget.project.clientPhone!,
              ),
          ];
    if (contacts.isEmpty) {
      _contactNameControllers.add(
        TextEditingController(text: _clientNameController.text),
      );
      _contactPhoneControllers.add(TextEditingController());
    } else {
      for (final contact in contacts) {
        final name = contact.name.trim();
        _contactNameControllers.add(
          TextEditingController(
            text:
                _contactNameControllers.isEmpty &&
                    (name.isEmpty || name == 'بدون اسم')
                ? _clientNameController.text
                : contact.name,
          ),
        );
        _contactPhoneControllers.add(
          TextEditingController(text: contact.phone),
        );
      }
    }
    _startDate = widget.project.hasStartDate ? widget.project.startDate : null;
    _endDate = widget.project.hasEndDate ? widget.project.endDate : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _clientNameController.dispose();
    _clientNicknameController.dispose();
    _googleMapLinkController.dispose();
    _projectValueController.dispose();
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
    final authState = context.watch<AuthBloc>().state;
    final canEditProjectValue =
        authState is AuthAuthenticated &&
        authState.user.isAdmin &&
        widget.project.type.name.toUpperCase() == 'DESIGN';

    return BlocListener<ProjectsBloc, ProjectsState>(
      listenWhen: (_, next) =>
          _savingFavorite &&
          (next is ProjectsError ||
              (next is ProjectUpdated && next.project.id == widget.project.id)),
      listener: (context, state) {
        if (state is ProjectUpdated) {
          Navigator.of(context).pop();
        } else {
          setState(() {
            _savingFavorite = false;
            _favoriteSaveFailed = true;
          });
        }
      },
      child: DialogKeyboardActions(
        onSubmit: _handleSave,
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
                    child: _buildForm(canEditProjectValue: canEditProjectValue),
                  ),
                ),

                if (_favoriteSaveFailed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'تعذّر حفظ التعديلات. حاول مرة أخرى.',
                      style: AppTextStyles.of(
                        context,
                      ).bodySmall.copyWith(color: AppColors.of(context).error),
                    ),
                  ),
                _buildFooter(),
              ],
            ),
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
            Icons.edit_outlined,
            color: AppColors.of(context).primary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'تعديل المشروع',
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

  Widget _buildForm({required bool canEditProjectValue}) {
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

          if (canEditProjectValue) ...[
            _buildTextField(
              controller: _projectValueController,
              label: 'قيمة المشروع',
              hint: 'أدخل القيمة الإجمالية',
              icon: Icons.payments_outlined,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final raw = value?.trim() ?? '';
                if (raw.isEmpty) {
                  return 'قيمة المشروع مطلوبة';
                }
                final parsed = double.tryParse(raw);
                if (parsed == null || parsed < 0) {
                  return 'أدخل قيمة مشروع صحيحة';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 24),

          if (!widget.project.archived) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: _isFavorite
                    ? AppColors.of(context).warning
                    : AppColors.of(context).textSecondary,
              ),
              title: const Text('إضافة إلى المفضلة'),
              subtitle: const Text('يظهر المشروع في صفحتك الرئيسية'),
              value: _isFavorite,
              onChanged: _savingFavorite
                  ? null
                  : (value) => setState(() => _isFavorite = value),
            ),
            const SizedBox(height: 16),
          ],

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
          if (widget.project.status.canEditProjectDates) ...[
            const SizedBox(height: 24),

            Text(
              'تواريخ المشروع',
              style: AppTextStyles.of(context).bodyLarge.copyWith(
                color: AppColors.of(context).textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            _buildDatePicker(
              label: 'تاريخ البداية',
              date: _startDate,
              onDateSelected: (date) {
                setState(() {
                  _startDate = date;
                  if (_endDate != null && _endDate!.isBefore(date)) {
                    _endDate = date;
                  }
                });
              },
            ),
            const SizedBox(height: 16),

            _buildDatePicker(
              label: 'تاريخ الانتهاء',
              date: _endDate,
              firstDate: _startDate,
              onDateSelected: (date) {
                setState(() {
                  _endDate = date;
                });
              },
            ),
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

  Widget _buildDatePicker({
    required String label,
    required DateTime? date,
    DateTime? firstDate,
    required Function(DateTime) onDateSelected,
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
            final earliestDate = firstDate ?? DateTime(2000);
            final initialDate = date ?? DateTime.now();
            final selectedDate = await showDatePicker(
              context: context,
              initialDate: initialDate.isBefore(earliestDate)
                  ? earliestDate
                  : initialDate,
              firstDate: earliestDate,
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
                      date != null
                          ? '${date.year}/${date.month}/${date.day}'
                          : 'اختر التاريخ',
                    ),
                    style: AppTextStyles.of(context).bodyMedium.copyWith(
                      color: date != null
                          ? AppColors.of(context).textPrimary
                          : AppColors.of(context).textMuted,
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
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: _savingFavorite ? null : _handleSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.of(context).primary,
              foregroundColor: AppColors.of(context).scaffoldBackground,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'حفظ التغييرات',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _handleSave() {
    if (_savingFavorite || !_formKey.currentState!.validate()) {
      return;
    }

    final contacts = _collectContacts();
    final authState = context.read<AuthBloc>().state;
    final canEditProjectValue =
        authState is AuthAuthenticated &&
        authState.user.isAdmin &&
        widget.project.type.name.toUpperCase() == 'DESIGN';
    final updatedProjectValue = canEditProjectValue
        ? double.tryParse(_projectValueController.text.trim()) ??
              widget.project.totalPrice
        : widget.project.totalPrice;

    // Create updated project entity
    final updatedProject = widget.project.copyWith(
      name: _nameController.text.trim(),
      startDate: _startDate,
      hasStartDate: _startDate != null,
      clientName: _clientNameController.text.trim(),
      clientNickname: _clientNicknameController.text.trim(),
      clientPhone: contacts.isEmpty ? '' : contacts.first.phone,
      clientContacts: contacts,
      googleMapLink: _googleMapLinkController.text.trim(),
      endDate: _endDate,
      hasEndDate: _endDate != null,
      totalPrice: updatedProjectValue,
    );

    final favoriteChanged = _isFavorite != widget.project.isFavorite;
    if (favoriteChanged) {
      setState(() {
        _savingFavorite = true;
        _favoriteSaveFailed = false;
      });
    }
    context.read<ProjectsBloc>().add(
      UpdateProject(
        updatedProject,
        isFavorite: favoriteChanged ? _isFavorite : null,
      ),
    );
    if (!favoriteChanged) Navigator.of(context).pop();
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
}
