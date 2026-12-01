import 'package:dio/dio.dart';
import 'package:rawnaq/core/network/dio_helper.dart';

class TenantRemoteDataSource {
  static const requestsPath = '/tenant-requests';
  static const tenantsPath = '/platform/tenants';

  Future<void> submit(Map<String, dynamic> payload) async {
    final response = await DioHelper.postData(
      url: requestsPath,
      data: payload,
      options: Options(extra: {'privatePayload': true, 'skipAuth': true}),
    );
    if (response.data case {
      'success': true,
      'code': 'TENANT_REQUEST_RECEIVED',
    }) {
      return;
    }
    throw const FormatException('Invalid request confirmation');
  }

  Future<List<Map<String, dynamic>>> list(String path) async {
    final response = await DioHelper.getData(
      url: path,
      options: Options(extra: {'privatePayload': true}),
    );
    final body = response.data as Map<String, dynamic>;
    if (body['success'] != true) throw const FormatException('Invalid list');
    return (body['data'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> approve(String id) async {
    final response = await DioHelper.postData(
      url: '$tenantsPath/requests/$id/approve',
    );
    if (response.data case {'success': true}) return;
    throw const FormatException('Invalid approval response');
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    final response = await DioHelper.patchData(
      url: '$tenantsPath/$id',
      data: payload,
    );
    if (response.data case {'success': true}) return;
    throw const FormatException('Invalid update response');
  }
}
