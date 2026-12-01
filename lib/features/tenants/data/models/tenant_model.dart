import '../../domain/entities/tenant.dart';

class TenantModel {
  static Tenant fromJson(Map<String, dynamic> json) => Tenant(
    id: json['id'] as String,
    name: json['name'] as String,
    status: TenantStatus.values.byName(
      (json['status'] as String).toLowerCase(),
    ),
    subscriptionStatus: SubscriptionStatus.values.byName(
      (json['subscriptionStatus'] as String).toLowerCase(),
    ),
    plan: json['subscriptionPlan'] as String?,
    expiresAt: switch (json['subscriptionEndsAt']) {
      final String value => DateTime.parse(value),
      _ => null,
    },
    contactEmail: switch (json['request']) {
      {'contactEmail': final String email} => email,
      _ => null,
    },
  );

  static Map<String, dynamic> updateJson(SubscriptionChange change) => {
    'status': change.status.name.toUpperCase(),
    'subscriptionStatus': change.subscriptionStatus.name.toUpperCase(),
    'subscriptionPlan': change.plan,
    if (change.changeExpiry)
      'subscriptionEndsAt': change.expiresAt?.toUtc().toIso8601String(),
  };
}

class TenantRequestModel {
  static TenantRequest fromJson(Map<String, dynamic> json) => TenantRequest(
    id: json['id'] as String,
    companyName: json['companyName'] as String,
    contactName: json['contactName'] as String,
    contactEmail: json['contactEmail'] as String,
  );

  static Map<String, dynamic> toJson(TenantRequest request, String password) =>
      {
        'companyName': request.companyName,
        'password': password,
        'contactName': request.contactName,
        'contactEmail': request.contactEmail,
      };
}
