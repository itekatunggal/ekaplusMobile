import 'dart:async';

import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/customer_point_summary_cubit.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'old scoped response cannot overwrite a newly selected customer',
    () async {
      final repository = _ControlledRepository();
      final cubit = CustomerPointSummaryCubit(repository);
      final first = _scope(101);
      final second = _scope(102);

      final oldRequest = cubit.loadScope(first);
      final newRequest = cubit.loadScope(second);
      repository.requests[second.identity]!.complete(_snapshot(second, 50));
      await newRequest;
      repository.requests[first.identity]!.complete(_snapshot(first, 999));
      await oldRequest;

      expect(cubit.state.scopeIdentity, second.identity);
      expect(cubit.state.availablePoint, 50);
      await cubit.close();
    },
  );
}

CustomerContext _scope(int id) => CustomerContext(
  refType: CustomerScopeType.bcid,
  refId: id,
  displayName: 'BC $id',
  gpid: 1001,
  gcid: 2001,
  bcid: id,
  descendantBcids: {id},
);

EkapoinSnapshot _snapshot(CustomerContext scope, int point) {
  final balance = LoyaltyBalance(
    totalPoint: point,
    redeemedPoint: 0,
    reservedPoint: 0,
    availablePoint: point,
    buckets: [
      LoyaltyPointBucket(
        earnedPoint: point,
        usedPoint: 0,
        reservedPoint: 0,
        availablePoint: point,
        expired: false,
        ready: true,
      ),
    ],
  );
  return EkapoinSnapshot(
    scope: scope,
    balance: balance,
    ledger: LoyaltyLedger(
      calculationId: 1,
      calculationName: 'C',
      earnedPoint: point,
      periodName: 'P',
      ready: true,
      expired: false,
    ),
    activities: const [],
    categoryPoints: const {},
    categorySources: const [],
    fetchedAt: DateTime(2026),
    isDemo: true,
  );
}

class _ControlledRepository implements EkapoinRepository {
  final requests = <String, Completer<EkapoinSnapshot>>{};
  @override
  bool get isDemo => true;
  @override
  void clearCache() {}
  @override
  Future<EkapoinSnapshot> getSnapshot(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) {
    final completer = Completer<EkapoinSnapshot>();
    requests[scope.identity] = completer;
    return completer.future;
  }

  @override
  Future<EkapoinHistoryPage> getHistory(
    CustomerContext scope, {
    int page = 1,
    int limit = 20,
  }) => throw UnimplementedError();
}
