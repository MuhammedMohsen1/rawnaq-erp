import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rawnaq/core/constants/app_colors.dart';
import 'package:rawnaq/core/constants/app_text_styles.dart';

import '../../domain/entities/tenant.dart';
import '../cubit/tenant_control_cubit.dart';
import 'tenant_status_labels.dart';
import 'tenant_subscription_dialog.dart';

class TenantControlContent extends StatelessWidget {
  const TenantControlContent({
    super.key,
    required this.state,
    required this.requestsOnly,
  });
  final TenantControlReady state;
  final bool requestsOnly;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TenantControlCubit>();
    final working = state is TenantControlWorking;
    final records = state.records;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'طلبات بانتظار الموافقة',
                style: AppTextStyles.of(context).h3,
              ),
            ),
            IconButton(
              tooltip: 'تحديث',
              onPressed: working ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (working) const LinearProgressIndicator(),
        if (state is TenantControlActionFailed)
          const Text('تعذر حفظ التغيير. حاول مرة أخرى.'),
        if (records.requests.isEmpty)
          const Text('لا توجد طلبات بانتظار المراجعة.'),
        for (final request in records.requests)
          TenantRequestCard(
            request: request,
            onApprove: requestsOnly || working || request.id == null
                ? null
                : () => cubit.approve(request.id!),
          ),
        if (!requestsOnly) ...[
          const SizedBox(height: 24),
          Text('اشتراكات الشركات', style: AppTextStyles.of(context).h3),
          const SizedBox(height: 12),
          if (records.tenants.isEmpty) const Text('لا توجد شركات.'),
          for (final tenant in records.tenants)
            TenantSubscriptionCard(
              tenant: tenant,
              onEdit: working
                  ? null
                  : () => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => TenantSubscriptionDialog(
                        tenant: tenant,
                        onSave: cubit.update,
                      ),
                    ),
            ),
        ],
      ],
    );
  }
}

class TenantRequestCard extends StatelessWidget {
  const TenantRequestCard({super.key, required this.request, this.onApprove});
  final TenantRequest request;
  final VoidCallback? onApprove;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.of(context).cardBackground,
    child: ListTile(
      title: Text(request.companyName),
      subtitle: Text([request.contactName, request.contactEmail].join(' · ')),
      trailing: onApprove == null
          ? null
          : TextButton(onPressed: onApprove, child: const Text('موافقة')),
    ),
  );
}

class TenantSubscriptionCard extends StatelessWidget {
  const TenantSubscriptionCard({super.key, required this.tenant, this.onEdit});
  final Tenant tenant;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final expiry = tenant.expiresAt?.toUtc().toIso8601String().split('T').first;
    return Card(
      color: AppColors.of(context).cardBackground,
      child: ListTile(
        title: Text(tenant.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                tenantStatusLabels[tenant.status]!,
                subscriptionStatusLabels[tenant.subscriptionStatus]!,
                if (tenant.plan case final plan?) plan,
                if (expiry != null) 'الانتهاء $expiry',
              ].join(' · '),
            ),
            SelectableText(tenant.id, textDirection: TextDirection.ltr),
            if (tenant.contactEmail case final email?)
              SelectableText(email, textDirection: TextDirection.ltr),
          ],
        ),
        trailing: IconButton(
          tooltip: 'تعديل الاشتراك',
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
      ),
    );
  }
}
