import '../entities/tenant.dart';
import '../repositories/tenant_repository.dart';

class SubmitTenantRequest {
  const SubmitTenantRequest(this._repository);
  final TenantRepository _repository;

  Future<void> call(TenantRequest request, String password) =>
      _repository.submit(request, password);
}

class ManageTenants {
  const ManageTenants(this._repository);
  final TenantRepository _repository;

  Future<({List<Tenant> tenants, List<TenantRequest> requests})> load({
    required bool requestsOnly,
  }) async {
    final tenants = requestsOnly ? <Tenant>[] : await _repository.tenants();
    final requests = await _repository.pendingRequests();
    return (
      tenants: List<Tenant>.unmodifiable(tenants),
      requests: List<TenantRequest>.unmodifiable(requests),
    );
  }

  Future<void> approve(String id) => _repository.approve(id);
  Future<void> update(SubscriptionChange change) => _repository.update(change);
}
