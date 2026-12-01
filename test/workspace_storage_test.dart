import 'package:flutter_test/flutter_test.dart';
import 'package:rawnaq/core/constants/app_constants.dart';
import 'package:rawnaq/core/network/network_config.dart';
import 'package:rawnaq/core/storage/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('workspace credentials do not read or erase another workspace', () async {
    final currentWorkspaceKey =
        'rawnaq.workspace:${NetworkConfig.baseUrl}:${AppConstants.tokenKey}';
    final otherWorkspaceKey =
        'rawnaq.workspace:https://other.example/api/v1:${AppConstants.tokenKey}';
    SharedPreferences.setMockInitialValues({
      AppConstants.tokenKey: 'legacy-token',
      currentWorkspaceKey: 'workspace-token',
      otherWorkspaceKey: 'other-workspace-token',
    });

    final storage = StorageServiceImpl();
    await storage.init();
    expect(
      await storage.getToken(),
      NetworkConfig.isolatedWorkspace ? 'workspace-token' : 'legacy-token',
    );

    await storage.setToken('updated-token');
    expect(storage.cachedToken, 'updated-token');
    await storage.clearAll();
    expect(await storage.getToken(), isNull);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(otherWorkspaceKey), 'other-workspace-token');
    if (NetworkConfig.isolatedWorkspace) {
      expect(preferences.getString(AppConstants.tokenKey), 'legacy-token');
    } else {
      expect(preferences.getString(currentWorkspaceKey), 'workspace-token');
    }
  });
}
