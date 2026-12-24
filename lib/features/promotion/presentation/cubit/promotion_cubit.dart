import 'dart:async';

import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/repositories/promotion_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PromotionStatus { loading, noCompany, ready, error }

class PromotionState extends Equatable {
  const PromotionState({
    this.status = PromotionStatus.loading,
    this.items = const [],
    this.scopeIdentity,
  });
  final PromotionStatus status;
  final List<Promotion> items;
  final String? scopeIdentity;
  @override
  List<Object?> get props => [status, items, scopeIdentity];
}

class PromotionCubit extends Cubit<PromotionState> {
  PromotionCubit(this._repository, this._companyCubit)
    : super(const PromotionState()) {
    _subscription = _companyCubit.stream.listen(_syncCompany);
    _syncCompany(_companyCubit.state);
  }

  final PromotionRepository _repository;
  final ActiveCompanyCubit _companyCubit;
  late final StreamSubscription<ActiveCompanyState> _subscription;
  int _version = 0;

  void _syncCompany(ActiveCompanyState companyState) {
    final scope = _scopeFrom(companyState);
    if (scope != null) {
      if (scope.identity != state.scopeIdentity) unawaited(_load(scope));
      return;
    }
    ++_version;
    emit(
      PromotionState(
        status: companyState is ActiveCompanyLoading
            ? PromotionStatus.loading
            : PromotionStatus.noCompany,
      ),
    );
  }

  CustomerContext? _scopeFrom(ActiveCompanyState companyState) =>
      companyState is ActiveCompanyReady ? companyState.activeContext : null;

  Future<void> load() async {
    final scope = _scopeFrom(_companyCubit.state);
    if (scope != null) await _load(scope);
  }

  Future<void> _load(CustomerContext scope) async {
    final version = ++_version;
    emit(
      PromotionState(
        status: PromotionStatus.loading,
        items: state.scopeIdentity == scope.identity ? state.items : const [],
        scopeIdentity: scope.identity,
      ),
    );
    try {
      final items = await _repository.getPromotions(scope: scope);
      if (version != _version || isClosed) return;
      emit(
        PromotionState(
          status: PromotionStatus.ready,
          items: items,
          scopeIdentity: scope.identity,
        ),
      );
    } catch (_) {
      if (version != _version || isClosed) return;
      emit(
        PromotionState(
          status: PromotionStatus.error,
          scopeIdentity: scope.identity,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    ++_version;
    await _subscription.cancel();
    await super.close();
  }
}
