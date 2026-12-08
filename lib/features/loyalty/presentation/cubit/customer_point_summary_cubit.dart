import 'package:bloc/bloc.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

enum CustomerPointSummaryStatus { initial, loading, success, failure }

class CustomerPointSummaryState {
  const CustomerPointSummaryState({
    this.status = CustomerPointSummaryStatus.initial,
    this.gpid,
    this.bcid,
    this.scopeIdentity,
    this.availablePoint = 0,
    this.nearestExpiry,
    this.periodName,
    this.calculationId,
    this.ready = false,
    this.isDemo = false,
  });

  final CustomerPointSummaryStatus status;
  final int? gpid;
  final String? bcid;
  final String? scopeIdentity;
  final int availablePoint;
  final DateTime? nearestExpiry;
  final String? periodName;
  final int? calculationId;
  final bool ready;
  final bool isDemo;
}

class CustomerPointSummaryCubit extends Cubit<CustomerPointSummaryState> {
  CustomerPointSummaryCubit(Object source)
    : _repository = source is EkapoinRepository ? source : null,
      _legacyService = source is LoyaltyService ? source : null,
      super(const CustomerPointSummaryState());

  final EkapoinRepository? _repository;
  final LoyaltyService? _legacyService;
  int _requestVersion = 0;

  Future<void> loadScope(
    CustomerContext? scope, {
    bool forceRefresh = false,
  }) async {
    final version = ++_requestVersion;
    if (scope == null || _repository == null) {
      emit(const CustomerPointSummaryState());
      return;
    }
    final previous = state;
    final hasExisting =
        previous.scopeIdentity == scope.identity &&
        previous.status == CustomerPointSummaryStatus.success;
    if (!hasExisting) {
      emit(
        CustomerPointSummaryState(
          status: CustomerPointSummaryStatus.loading,
          gpid: scope.gpid,
          bcid: scope.branchCustomerCode ?? scope.bcid?.toString(),
          scopeIdentity: scope.identity,
          isDemo: _repository.isDemo,
        ),
      );
    }
    try {
      final snapshot = await _repository.getSnapshot(
        scope,
        forceRefresh: forceRefresh,
      );
      if (version != _requestVersion || isClosed) return;
      _emitBalance(
        snapshot.balance,
        gpid: scope.gpid,
        bcid: scope.branchCustomerCode ?? scope.bcid?.toString(),
        scopeIdentity: scope.identity,
        periodName: snapshot.ledger.periodName,
        calculationId: snapshot.ledger.calculationId,
        isDemo: snapshot.isDemo,
      );
    } catch (_) {
      if (version != _requestVersion || isClosed) return;
      emit(
        hasExisting
            ? previous
            : CustomerPointSummaryState(
                status: CustomerPointSummaryStatus.failure,
                gpid: scope.gpid,
                bcid: scope.branchCustomerCode ?? scope.bcid?.toString(),
                scopeIdentity: scope.identity,
                isDemo: _repository.isDemo,
              ),
      );
    }
  }

  /// Compatibility entry point for the existing BC-only production flow.
  Future<void> load(int? gpid, {String? bcid}) async {
    final version = ++_requestVersion;
    final normalizedBcid = bcid?.trim() ?? '';
    if (gpid == null ||
        gpid <= 0 ||
        normalizedBcid.isEmpty ||
        _legacyService == null) {
      emit(const CustomerPointSummaryState());
      return;
    }
    final previous = state;
    final hasExisting =
        previous.gpid == gpid &&
        previous.bcid == normalizedBcid &&
        previous.status == CustomerPointSummaryStatus.success;
    if (!hasExisting) {
      emit(
        CustomerPointSummaryState(
          status: CustomerPointSummaryStatus.loading,
          gpid: gpid,
          bcid: normalizedBcid,
        ),
      );
    }
    try {
      final balance = await _legacyService.getBalance(normalizedBcid);
      if (version != _requestVersion || isClosed) return;
      _emitBalance(balance, gpid: gpid, bcid: normalizedBcid);
    } catch (_) {
      if (version != _requestVersion || isClosed) return;
      emit(
        hasExisting
            ? previous
            : CustomerPointSummaryState(
                status: CustomerPointSummaryStatus.failure,
                gpid: gpid,
                bcid: normalizedBcid,
              ),
      );
    }
  }

  void _emitBalance(
    LoyaltyBalance balance, {
    int? gpid,
    String? bcid,
    String? scopeIdentity,
    String? periodName,
    int? calculationId,
    bool isDemo = false,
  }) {
    final expiries =
        balance.buckets
            .where((item) => !item.expired && item.validTo != null)
            .map((item) => item.validTo!)
            .toList()
          ..sort();
    emit(
      CustomerPointSummaryState(
        status: CustomerPointSummaryStatus.success,
        gpid: gpid,
        bcid: bcid,
        scopeIdentity: scopeIdentity,
        availablePoint: balance.availablePoint,
        nearestExpiry: expiries.isEmpty ? null : expiries.first,
        periodName: periodName,
        calculationId: calculationId,
        ready: balance.buckets.any((item) => item.ready),
        isDemo: isDemo,
      ),
    );
  }
}
