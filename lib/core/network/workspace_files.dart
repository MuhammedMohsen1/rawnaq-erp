import '../di/injection_container.dart';
import '../storage/storage_service.dart';
import 'network_config.dart';

class WorkspaceFiles {
  static final _tenantUploads = RegExp(
    r'^/tenants/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/api/v1/uploads/',
  );

  static bool requiresAuthentication(String url) {
    final asset = Uri.tryParse(url);
    final api = Uri.parse(NetworkConfig.baseUrl);
    if (asset == null ||
        !asset.hasAuthority ||
        asset.scheme != api.scheme ||
        asset.host != api.host ||
        asset.port != api.port) {
      return false;
    }
    return _tenantUploads.hasMatch(asset.path) ||
        (NetworkConfig.protectedUploads &&
            asset.path.startsWith('${api.path}/uploads/'));
  }

  static Map<String, String> headers(String url) {
    if (!requiresAuthentication(url) || !getIt.isRegistered<StorageService>()) {
      return const {};
    }
    final storage = getIt<StorageService>();
    final token = storage is StorageServiceImpl ? storage.cachedToken : null;
    return token == null || token.isEmpty
        ? const {}
        : {'Authorization': 'Bearer $token'};
  }
}
