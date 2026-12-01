import '../../domain/entities/tenant.dart';

const tenantStatusLabels = {
  TenantStatus.provisioning: 'قيد التجهيز',
  TenantStatus.active: 'مفعّلة',
  TenantStatus.suspended: 'موقوفة',
};

const subscriptionStatusLabels = {
  SubscriptionStatus.trial: 'تجريبي',
  SubscriptionStatus.active: 'نشط',
  SubscriptionStatus.suspended: 'موقوف',
  SubscriptionStatus.cancelled: 'ملغى',
};
