import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tenant.dart';
import '../../domain/usecases/tenant_usecases.dart';

typedef TenantRecords = ({List<Tenant> tenants, List<TenantRequest> requests});

sealed class TenantControlState {
  const TenantControlState();
}

final class TenantControlLoading extends TenantControlState {
  const TenantControlLoading();
}

final class TenantControlFailed extends TenantControlState {
  const TenantControlFailed(this.failure);
  final TenantFailure failure;
}

class TenantControlReady extends TenantControlState {
  const TenantControlReady(this.records);
  final TenantRecords records;
}

final class TenantControlWorking extends TenantControlReady {
  const TenantControlWorking(super.records);
}

final class TenantControlActionFailed extends TenantControlReady {
  const TenantControlActionFailed(super.records);
}

class TenantControlCubit extends Cubit<TenantControlState> {
  TenantControlCubit(this._manage, {required this.requestsOnly})
    : super(const TenantControlLoading());

  final ManageTenants _manage;
  final bool requestsOnly;

  Future<void> load() async {
    if (state is TenantControlWorking) return;
    emit(const TenantControlLoading());
    await _fetch();
  }

  Future<void> _fetch() async {
    try {
      final records = await _manage.load(requestsOnly: requestsOnly);
      if (!isClosed) emit(TenantControlReady(records));
    } on TenantFailure catch (failure) {
      if (!isClosed) emit(TenantControlFailed(failure));
    }
  }

  Future<void> approve(String id) => _change(() => _manage.approve(id));

  Future<bool> update(SubscriptionChange change) =>
      _change(() => _manage.update(change));

  Future<bool> _change(Future<void> Function() action) async {
    final current = state;
    if (requestsOnly ||
        current is! TenantControlReady ||
        current is TenantControlWorking) {
      return false;
    }
    emit(TenantControlWorking(current.records));
    try {
      await action();
      if (!isClosed) await _fetch();
      return true;
    } on TenantFailure {
      if (!isClosed) emit(TenantControlActionFailed(current.records));
      return false;
    }
  }
}
