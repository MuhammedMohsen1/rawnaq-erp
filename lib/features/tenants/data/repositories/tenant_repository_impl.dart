import 'package:dio/dio.dart';

import '../../domain/entities/tenant.dart';
import '../../domain/repositories/tenant_repository.dart';
import '../datasources/tenant_remote_data_source.dart';
import '../models/tenant_model.dart';

class TenantRepositoryImpl implements TenantRepository {
  const TenantRepositoryImpl(this._remote);
  final TenantRemoteDataSource _remote;

  @override
  Future<void> submit(TenantRequest request, String password) =>
      _run(() => _remote.submit(TenantRequestModel.toJson(request, password)));

  @override
  Future<List<TenantRequest>> pendingRequests() => _run(
    () async => (await _remote.list(
      TenantRemoteDataSource.requestsPath,
    )).map(TenantRequestModel.fromJson).toList(),
  );

  @override
  Future<List<Tenant>> tenants() => _run(
    () async => (await _remote.list(
      TenantRemoteDataSource.tenantsPath,
    )).map(TenantModel.fromJson).toList(),
  );

  @override
  Future<void> approve(String requestId) =>
      _run(() => _remote.approve(requestId));

  @override
  Future<void> update(SubscriptionChange change) => _run(
    () => _remote.update(change.tenantId, TenantModel.updateJson(change)),
  );

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw switch (error.response?.statusCode) {
        401 || 403 => TenantFailure.forbidden,
        409 => TenantFailure.duplicate,
        429 => TenantFailure.rateLimited,
        _ => TenantFailure.unavailable,
      };
    } on FormatException {
      throw TenantFailure.unavailable;
    } on TypeError {
      throw TenantFailure.unavailable;
    } on ArgumentError {
      throw TenantFailure.unavailable;
    }
  }
}
