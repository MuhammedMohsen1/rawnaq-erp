import 'package:flutter/material.dart';
import 'package:rawnaq/core/widgets/custom_text_field.dart';

import '../../domain/entities/tenant.dart';
import 'tenant_status_labels.dart';

class TenantSubscriptionDialog extends StatefulWidget {
  const TenantSubscriptionDialog({
    super.key,
    required this.tenant,
    required this.onSave,
  });

  final Tenant tenant;
  final Future<bool> Function(SubscriptionChange) onSave;

  @override
  State<TenantSubscriptionDialog> createState() =>
      _TenantSubscriptionDialogState();
}

class _TenantSubscriptionDialogState extends State<TenantSubscriptionDialog> {
  late TenantStatus _status = widget.tenant.status;
  late SubscriptionStatus _subscriptionStatus =
      widget.tenant.subscriptionStatus;
  late final _plan = TextEditingController(text: widget.tenant.plan);
  late final _initialExpiry =
      widget.tenant.expiresAt?.toUtc().toIso8601String().split('T').first ?? '';
  late final _expiry = TextEditingController(text: _initialExpiry);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _plan.dispose();
    _expiry.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final expiry = _expiry.text.trim();
    final date = DateTime.tryParse(expiry);
    if (_saving) return;
    if (expiry.isNotEmpty &&
        (date == null || date.toIso8601String().split('T').first != expiry)) {
      setState(() => _error = 'أدخل تاريخاً صالحاً بصيغة YYYY-MM-DD.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final plan = _plan.text.trim();
      final saved = await widget.onSave(
        SubscriptionChange(
          tenantId: widget.tenant.id,
          status: _status,
          subscriptionStatus: _subscriptionStatus,
          plan: plan.isEmpty ? null : plan,
          changeExpiry: expiry != _initialExpiry,
          expiresAt: expiry.isEmpty
              ? null
              : DateTime.parse('${expiry}T23:59:59.999Z'),
        ),
      );
      if (!mounted) return;
      if (saved) {
        Navigator.of(context).pop();
      } else {
        setState(() => _error = 'تعذر حفظ إعدادات الشركة.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.tenant.name),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusField<TenantStatus>(
              label: 'حالة الشركة',
              value: _status,
              labels: tenantStatusLabels,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _status = value!),
            ),
            _StatusField<SubscriptionStatus>(
              label: 'حالة الاشتراك',
              value: _subscriptionStatus,
              labels: subscriptionStatusLabels,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _subscriptionStatus = value!),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'خطة الاشتراك',
              controller: _plan,
              enabled: !_saving,
              maxLength: 80,
            ),
            CustomTextField(
              label: 'تاريخ الانتهاء (UTC)',
              hint: 'YYYY-MM-DD',
              controller: _expiry,
              enabled: !_saving,
            ),
            if (_error case final message?) Text(message),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'جارٍ الحفظ' : 'حفظ'),
        ),
      ],
    );
  }
}

class _StatusField<T> extends StatelessWidget {
  const _StatusField({
    required this.label,
    required this.value,
    required this.labels,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> labels;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in labels.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: onChanged,
    );
  }
}
