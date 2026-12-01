import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tenant.dart';
import '../../domain/usecases/tenant_usecases.dart';

sealed class TenantRequestState {
  const TenantRequestState();
}

final class TenantRequestInitial extends TenantRequestState {
  const TenantRequestInitial();
}

final class TenantRequestSending extends TenantRequestState {
  const TenantRequestSending();
}

final class TenantRequestSent extends TenantRequestState {
  const TenantRequestSent();
}

final class TenantRequestFailed extends TenantRequestState {
  const TenantRequestFailed(this.failure);
  final TenantFailure failure;
}

class TenantRequestCubit extends Cubit<TenantRequestState> {
  TenantRequestCubit(this._submit) : super(const TenantRequestInitial());
  final SubmitTenantRequest _submit;

  Future<void> submit(TenantRequest request, String password) async {
    if (state is TenantRequestSending || state is TenantRequestSent) return;
    emit(const TenantRequestSending());
    try {
      await _submit(request, password);
      if (!isClosed) emit(const TenantRequestSent());
    } on TenantFailure catch (failure) {
      if (!isClosed) emit(TenantRequestFailed(failure));
    }
  }
}
