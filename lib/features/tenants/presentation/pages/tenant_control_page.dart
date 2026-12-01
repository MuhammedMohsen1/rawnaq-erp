import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rawnaq/core/di/injection_container.dart';
import 'package:rawnaq/core/network/network_config.dart';
import 'package:rawnaq/features/auth/presentation/bloc/auth_bloc.dart';

import '../../domain/entities/tenant.dart';
import '../cubit/tenant_control_cubit.dart';
import '../widgets/tenant_control_content.dart';

class TenantControlPage extends StatelessWidget {
  const TenantControlPage({super.key, this.requestsOnly = false});

  final bool requestsOnly;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (NetworkConfig.isolatedWorkspace ||
        auth is! AuthAuthenticated ||
        !auth.user.isAdmin) {
      return const Center(child: Text('ليس لديك صلاحية عرض هذه الصفحة.'));
    }
    return BlocProvider(
      create: (_) =>
          TenantControlCubit(getIt(), requestsOnly: requestsOnly)..load(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: BlocBuilder<TenantControlCubit, TenantControlState>(
          builder: (context, state) => switch (state) {
            TenantControlLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            TenantControlFailed(:final failure) => TenantControlError(
              failure: failure,
            ),
            TenantControlReady() => TenantControlContent(
              state: state,
              requestsOnly: requestsOnly,
            ),
          },
        ),
      ),
    );
  }
}

class TenantControlError extends StatelessWidget {
  const TenantControlError({super.key, required this.failure});
  final TenantFailure failure;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          failure == TenantFailure.forbidden
              ? 'ليس لديك صلاحية عرض هذه الصفحة.'
              : 'تعذر تحميل البيانات.',
        ),
        if (failure != TenantFailure.forbidden)
          TextButton(
            onPressed: context.read<TenantControlCubit>().load,
            child: const Text('إعادة المحاولة'),
          ),
      ],
    ),
  );
}
