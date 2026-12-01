import '../entities/tenant.dart';

abstract interface class TenantRepository {
  Future<void> submit(TenantRequest request, String password);
  Future<List<TenantRequest>> pendingRequests();
  Future<List<Tenant>> tenants();
  Future<void> approve(String requestId);
  Future<void> update(SubscriptionChange change);
}
