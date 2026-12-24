import 'dart:io';

import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/repositories/customer_context_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory temp;
  late CustomerContext gp;
  late CustomerContext gc;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('ekaplus-context-test');
    Hive.init(temp.path);
    await Hive.openBox('auth_user_box');
    await SessionManager.saveUser({'id': 42});
    gp = const CustomerContext(
      refType: CustomerScopeType.gpid,
      refId: 1,
      displayName: 'GP',
      gpid: 1,
      descendantBcids: {100},
    );
    gc = const CustomerContext(
      refType: CustomerScopeType.gcid,
      refId: 10,
      displayName: 'GC',
      gpid: 1,
      gcid: 10,
      descendantBcids: {100},
    );
  });

  tearDown(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test('persists and restores scope for the same user and data mode', () async {
    final repository = _ContextRepository([gp, gc]);
    final first = ActiveCompanyCubit(
      customerContextRepository: repository,
      ekapoinRepository: _NoopEkapoinRepository(),
    );
    await first.loadCompaniesAndResolveActive();
    expect((first.state as ActiveCompanyReady).activeContext, gp);
    await first.setActiveContext(gc);
    await first.close();

    final restored = ActiveCompanyCubit(
      customerContextRepository: repository,
      ekapoinRepository: _NoopEkapoinRepository(),
    );
    await restored.loadCompaniesAndResolveActive();
    expect((restored.state as ActiveCompanyReady).activeContext, gc);
    await restored.close();
  });

  test(
    'does not restore another data mode and rejects unavailable scope',
    () async {
      await SessionManager.saveActiveCustomerContext(
        userId: '42',
        dataMode: 'demo:other',
        refType: 'gcid',
        refId: 10,
      );
      final cubit = ActiveCompanyCubit(
        customerContextRepository: _ContextRepository([gp]),
        ekapoinRepository: _NoopEkapoinRepository(),
      );
      await cubit.loadCompaniesAndResolveActive();
      expect((cubit.state as ActiveCompanyReady).activeContext, gp);
      expect(await cubit.setActiveContext(gc), isFalse);
      await cubit.close();
    },
  );
}

class _ContextRepository implements CustomerContextRepository {
  _ContextRepository(this.contexts);
  final List<CustomerContext> contexts;
  @override
  String get dataMode => 'demo:test';
  @override
  bool get isDemo => true;
  @override
  Future<CustomerContextResult> load() async =>
      CustomerContextResult(contexts: contexts, companies: const []);
}

class _NoopEkapoinRepository implements EkapoinRepository {
  @override
  bool get isDemo => true;
  @override
  void clearCache() {}

  @override
  Future<Never> getBalance(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) => throw UnimplementedError();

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
