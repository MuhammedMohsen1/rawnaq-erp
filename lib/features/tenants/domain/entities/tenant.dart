enum TenantStatus { provisioning, active, suspended }

enum SubscriptionStatus { trial, active, suspended, cancelled }

class TenantRequest {
  const TenantRequest({
    this.id,
    required this.companyName,
    required this.contactName,
    required this.contactEmail,
  });

  final String? id;
  final String companyName;
  final String contactName;
  final String contactEmail;
}

class Tenant {
  const Tenant({
    required this.id,
    required this.name,
    required this.status,
    required this.subscriptionStatus,
    this.plan,
    this.expiresAt,
    this.contactEmail,
  });

  final String id;
  final String name;
  final TenantStatus status;
  final SubscriptionStatus subscriptionStatus;
  final String? plan;
  final DateTime? expiresAt;
  final String? contactEmail;
}

class SubscriptionChange {
  const SubscriptionChange({
    required this.tenantId,
    required this.status,
    required this.subscriptionStatus,
    required this.plan,
    required this.changeExpiry,
    required this.expiresAt,
  });

  final String tenantId;
  final TenantStatus status;
  final SubscriptionStatus subscriptionStatus;
  final String? plan;
  final bool changeExpiry;
  final DateTime? expiresAt;
}

enum TenantFailure implements Exception {
  forbidden,
  duplicate,
  rateLimited,
  unavailable,
}
