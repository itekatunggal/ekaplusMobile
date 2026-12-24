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
      repository.requests[second.identity]!.complete(_balance(50));
      await newRequest;
      repository.requests[first.identity]!.complete(_balance(999));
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

LoyaltyBalance _balance(int point) => LoyaltyBalance(
  totalPoint: point,
  redeemedPoint: 0,
  reservedPoint: 0,
  availablePoint: point,
  buckets: const [],
);

class _ControlledRepository implements EkapoinRepository {
  final requests = <String, Completer<LoyaltyBalance>>{};
  @override
  bool get isDemo => true;
  @override
  void clearCache() {}
  @override
  Future<LoyaltyBalance> getBalance(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) {
    final completer = Completer<LoyaltyBalance>();
    requests[scope.identity] = completer;
    return completer.future;
  }

  @override
  Future<EkapoinSnapshot> getSnapshot(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) => throw UnimplementedError();

  @override
  Future<EkapoinHistoryPage> getHistory(
    CustomerContext scope, {
    int page = 1,
    int limit = 20,
  }) => throw UnimplementedError();
}
