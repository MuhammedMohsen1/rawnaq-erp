import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rawnaq/core/di/injection_container.dart';
import '../../domain/entities/tenant.dart';
import '../cubit/tenant_request_cubit.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';

class TenantRequestDialog extends StatelessWidget {
  const TenantRequestDialog({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<TenantRequestCubit>(),
    child: const TenantRequestForm(),
  );
}

class TenantRequestForm extends StatefulWidget {
  const TenantRequestForm({super.key});

  @override
  State<TenantRequestForm> createState() => _TenantRequestFormState();
}

class _TenantRequestFormState extends State<TenantRequestForm> {
  final _form = GlobalKey<FormState>();
  final _company = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _company.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 2 || length > 120
        ? 'أدخل اسماً من حرفين إلى ١٢٠ حرفاً'
        : null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    return email.length > 254 || Validators.validateEmail(email) != null
        ? 'أدخل بريداً إلكترونياً صالحاً'
        : null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.runes.length < 12) {
      return 'استخدم ١٢ حرفاً على الأقل';
    }
    if (utf8.encode(value).length > 72) {
      return 'كلمة المرور طويلة جداً';
    }
    return null;
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    context.read<TenantRequestCubit>().submit(
      TenantRequest(
        companyName: _company.text.trim(),
        contactName: _name.text.trim(),
        contactEmail: _email.text.trim(),
      ),
      _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TenantRequestCubit>().state;
    final submitting = state is TenantRequestSending;
    final submitted = state is TenantRequestSent;
    final error = switch (state) {
      TenantRequestFailed(failure: TenantFailure.rateLimited) =>
        'محاولات كثيرة. حاول مجدداً بعد دقيقة.',
      TenantRequestFailed(failure: TenantFailure.duplicate) =>
        'يوجد طلب لهذا البريد الإلكتروني بالفعل.',
      TenantRequestFailed() => 'تعذر إرسال الطلب. حاول مرة أخرى.',
      _ => null,
    };
    return PopScope(
      canPop: !submitting,
      child: AlertDialog(
        scrollable: true,
        title: const Text('طلب إنشاء حساب'),
        content: SizedBox(
          width: 400,
          child: submitted
              ? const Text('تم استلام طلبك وهو بانتظار مراجعة إدارة النظام.')
              : Form(
                  key: _form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'اختر بريداً إلكترونياً وكلمة مرور لتسجيل الدخول بعد الموافقة وتجهيز الشركة.',
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: 'اسم الشركة',
                        controller: _company,
                        enabled: !submitting,
                        validator: _validateName,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'اسم مسؤول الحساب',
                        controller: _name,
                        enabled: !submitting,
                        validator: _validateName,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'البريد الإلكتروني',
                        controller: _email,
                        enabled: !submitting,
                        validator: _validateEmail,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'كلمة المرور',
                        controller: _password,
                        enabled: !submitting,
                        obscureText: true,
                        validator: _validatePassword,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'تأكيد كلمة المرور',
                        controller: _confirmPassword,
                        enabled: !submitting,
                        obscureText: true,
                        validator: (value) => value == _password.text
                            ? null
                            : 'كلمتا المرور غير متطابقتين',
                      ),
                      if (error case final message?) ...[
                        const SizedBox(height: 12),
                        Text(message, semanticsLabel: message),
                      ],
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: submitting ? null : () => Navigator.of(context).pop(),
            child: Text(submitted ? 'إغلاق' : 'إلغاء'),
          ),
          if (!submitted)
            CustomButton(
              text: 'إرسال الطلب',
              onPressed: _submit,
              isLoading: submitting,
            ),
        ],
      ),
    );
  }
}
