import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/repositories/customer_context_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_summary_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('memakai perusahaan global dan menampilkan semua cabang', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const scope = CustomerContext(
      refType: CustomerScopeType.gcid,
      refId: 2001,
      displayName: 'Honda Motor PT',
      gpid: 1001,
      gcid: 2001,
      descendantBcids: {101, 102},
    );
    final companyCubit = _ReadyActiveCompanyCubit(scope);
    addTearDown(companyCubit.close);

    await tester.pumpWidget(
      BlocProvider<ActiveCompanyCubit>.value(
        value: companyCubit,
        child: const MaterialApp(home: SalesOrderSummaryPage()),
      ),
    );
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Honda Motor PT').evaluate().isNotEmpty) break;
    }

    expect(find.text('Honda Motor PT'), findsOneWidget);
    expect(find.text('Semua Cabang'), findsOneWidget);
    expect(find.text('Semua Status'), findsOneWidget);
    expect(find.text('Rp 20.000.000'), findsOneWidget);
    expect(find.textContaining('Bogor'), findsOneWidget);
    expect(find.textContaining('Palembang'), findsOneWidget);
    expect(find.textContaining('Medan'), findsNothing);
  });
}

class _ReadyActiveCompanyCubit extends ActiveCompanyCubit {
  _ReadyActiveCompanyCubit(CustomerContext scope)
    : super(
        customerContextRepository: _ContextRepository(),
        ekapoinRepository: _NoopEkapoinRepository(),
      ) {
    emit(
      ActiveCompanyReady(
        companies: const [],
        activeCompany: null,
        activeBcid: null,
        availableContexts: [scope],
        activeContext: scope,
        isDemo: true,
      ),
    );
  }
}

class _ContextRepository implements CustomerContextRepository {
  @override
  String get dataMode => 'test';

  @override
  bool get isDemo => true;

  @override
  Future<CustomerContextResult> load() async =>
      const CustomerContextResult(contexts: [], companies: []);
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
  Future<EkapoinHistoryPage> getHistory(
    CustomerContext scope, {
    int page = 1,
    int limit = 20,
  }) => throw UnimplementedError();

  @override
  Future<EkapoinSnapshot> getSnapshot(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) => throw UnimplementedError();
}
