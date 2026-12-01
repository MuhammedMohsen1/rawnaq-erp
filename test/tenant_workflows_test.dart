import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rawnaq/core/di/injection_container.dart';
import 'package:rawnaq/core/network/dio_helper.dart';
import 'package:rawnaq/features/tenants/domain/entities/tenant.dart';
import 'package:rawnaq/features/tenants/domain/usecases/tenant_usecases.dart';
import 'package:rawnaq/features/tenants/presentation/cubit/tenant_control_cubit.dart';
import 'package:rawnaq/features/tenants/presentation/widgets/tenant_request_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setupDI();
  });

  tearDown(() => getIt.reset());

  testWidgets('request form sends company details and shows confirmation', (
    tester,
  ) async {
    RequestOptions? submitted;
    DioHelper.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          submitted = request;
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 201,
              data: {'success': true, 'code': 'TENANT_REQUEST_RECEIVED'},
            ),
          );
        },
      ),
    );

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TenantRequestDialog())),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Example company');
    await tester.enterText(fields.at(1), 'Example admin');
    await tester.enterText(fields.at(2), 'owner@example.com');
    await tester.ensureVisible(fields.at(3));
    await tester.enterText(fields.at(3), 'Applicant-Password1');
    await tester.ensureVisible(fields.at(4));
    await tester.enterText(fields.at(4), 'Applicant-Password1');
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(submitted?.method, 'POST');
    expect(submitted?.path, '/tenant-requests');
    expect(submitted?.headers.containsKey('Authorization'), isFalse);
    expect(submitted?.data, {
      'companyName': 'Example company',
      'contactName': 'Example admin',
      'contactEmail': 'owner@example.com',
      'password': 'Applicant-Password1',
    });
    expect(
      find.text('تم استلام طلبك وهو بانتظار مراجعة إدارة النظام.'),
      findsOneWidget,
    );
  });

  test(
    'control loads typed records, approves and updates a subscription',
    () async {
      final requests = <RequestOptions>[];
      var pending = true;
      var plan = 'Trial';
      DioHelper.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            final Object? data;
            if (request.method == 'POST') {
              pending = false;
              data = null;
            } else if (request.method == 'PATCH') {
              plan = (request.data as Map)['subscriptionPlan'] as String;
              data = null;
            } else if (request.path == '/tenant-requests') {
              data = [
                if (pending)
                  {
                    'id': 'req-1',
                    'companyName': 'Example company',
                    'contactName': 'Example admin',
                    'contactEmail': 'owner@example.com',
                  },
              ];
            } else {
              data = [
                {
                  'id': 'tenant-1',
                  'name': 'Rawnaq',
                  'status': 'ACTIVE',
                  'subscriptionStatus': 'TRIAL',
                  'subscriptionPlan': plan,
                },
              ];
            }
            handler.resolve(
              Response(
                requestOptions: request,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
      final cubit = TenantControlCubit(
        getIt<ManageTenants>(),
        requestsOnly: false,
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(
        (cubit.state as TenantControlReady).records.requests.single.id,
        'req-1',
      );
      await cubit.approve('req-1');
      expect((cubit.state as TenantControlReady).records.requests, isEmpty);

      expect(
        await cubit.update(
          const SubscriptionChange(
            tenantId: 'tenant-1',
            status: TenantStatus.active,
            subscriptionStatus: SubscriptionStatus.trial,
            plan: 'Annual',
            changeExpiry: false,
            expiresAt: null,
          ),
        ),
        isTrue,
      );
      expect(
        (cubit.state as TenantControlReady).records.tenants.single.plan,
        'Annual',
      );
      final patch = requests.singleWhere(
        (request) => request.method == 'PATCH',
      );
      expect(patch.path, '/platform/tenants/tenant-1');
      expect((patch.data as Map).containsKey('subscriptionEndsAt'), isFalse);
      expect(
        requests.singleWhere((request) => request.method == 'POST').path,
        '/platform/tenants/requests/req-1/approve',
      );
    },
  );
}
