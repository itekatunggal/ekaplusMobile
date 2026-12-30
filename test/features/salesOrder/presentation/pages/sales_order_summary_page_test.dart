import 'dart:async';
import 'dart:convert';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/pages/billing_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../fixture.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/repositories/customer_context_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_summary_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';

void main() {
  testWidgets('pesanan tampil sebelum halaman berikutnya diminta saat scroll', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final cubit = _ReadyActiveCompanyCubit(fixtureScope);
    addTearDown(cubit.close);
    final requests = <Map<String, dynamic>>[];
    final nextPage = Completer<void>();
    final service = CustomerTransactions(
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        requests.add(body);
        final page = body['page'];
        if (page == 2 && requests.length == 2) {
          await nextPage.future;
          return http.Response('Server unavailable', 503);
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              ...body,
              'grand_total': 29987687742.5,
              'branches': [
                {'branch_id': 56, 'city': 'Bogor'},
              ],
              'pagination': {
                'page': page,
                'has_next': page == 1,
                'total_pages': 2,
              },
              'transactions': [
                for (final number
                    in page == 1
                        ? List.generate(20, (index) => index + 1)
                        : [20, 21])
                  {
                    'name': 'SO-$number',
                    'transaction_no': 'SO-$number-BGR',
                    'branch_id': 56,
                    'city': 'Bogor',
                    'grand_total': 1000,
                    'status': 'Completed',
                    'transaction_date': '2026-12-29',
                  },
              ],
            },
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      BlocProvider<ActiveCompanyCubit>.value(
        value: cubit,
        child: MaterialApp(home: SalesOrderSummaryPage(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SO-1'), findsOneWidget);
    expect(find.text('Rp 29.987.687.742,5'), findsOneWidget);
    expect(requests.map((request) => request['page']), [1]);

    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(requests.map((request) => request['page']), [1, 2]);
    expect(requests.last, {...requests.first, 'page': 2});
    scroll.position.jumpTo(0);
    await tester.pump();
    expect(find.text('SO-1'), findsOneWidget);
    nextPage.complete();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Coba Lagi'), 250);
    expect(requests, hasLength(2));
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('SO-21'), 150);
    await tester.pumpAndSettle();
    expect(find.text('SO-20'), findsOneWidget);
    expect(find.text('SO-21'), findsOneWidget);
    expect(requests.map((request) => request['page']), [1, 2, 2]);
    expect(requests.last, requests[1]);
    scroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Rp 29.987.687.742,5'), findsOneWidget);
  });

  testWidgets('respons lama tidak menggantikan perusahaan yang baru dipilih', (
    tester,
  ) async {
    final first = Completer<void>();
    final calls = <Map>[];
    final cubit = _ReadyActiveCompanyCubit(fixtureScope);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<ActiveCompanyCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: SalesOrderSummaryPage(
            service: fixtureService(calls: calls, delayFirst: first.future),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(calls.single['level'], 'gpid');
    expect(find.byType(Shimmer), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    cubit.select(
      const CustomerContext(
        refType: CustomerScopeType.gcid,
        refId: 2001,
        displayName: 'Honda Motor PT',
        descendantBcids: {101, 102},
      ),
    );
    await tester.pumpAndSettle();
    expect(calls.last['id'], 2001);
    expect(find.byType(Shimmer), findsNothing);
    first.complete();
    await tester.pumpAndSettle();
    expect(find.text('Rp 20.000.000'), findsOneWidget);
    expect(find.textContaining('Medan'), findsNothing);
  });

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
    final calls = <Map>[];
    final companyCubit = _ReadyActiveCompanyCubit(scope);
    addTearDown(companyCubit.close);
    const longBranch = 'PALEMBANG SUMATERA SELATAN CABANG UTAMA';
    final branchFilter = find.byKey(
      const ValueKey('sales-order-branch-filter'),
    );
    Finder filterValue(String label) =>
        find.descendant(of: branchFilter, matching: find.text(label));

    await tester.pumpWidget(
      BlocProvider<ActiveCompanyCubit>.value(
        value: companyCubit,
        child: MaterialApp(
          home: SalesOrderSummaryPage(
            service: fixtureService(
              calls: calls,
              branchLabels: {202: longBranch},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Honda Motor PT'), findsOneWidget);
    expect(find.text('Semua Cabang'), findsOneWidget);
    expect(find.text('Semua Status'), findsOneWidget);
    expect(find.text('Rp 20.000.000'), findsOneWidget);
    expect(find.textContaining('Bogor'), findsOneWidget);
    expect(find.textContaining('Palembang'), findsOneWidget);
    expect(find.textContaining('Medan'), findsNothing);
    await tester.tap(find.text('Semua Cabang'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    Finder inSheet(String label) =>
        find.descendant(of: sheet, matching: find.text(label)).last;

    await tester.tap(inSheet('BOGOR'));
    await tester.pump();
    await tester.tap(inSheet(longBranch));
    await tester.pump();
    expect(find.byType(InputChip), findsNWidgets(2));
    expect(calls, hasLength(1));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(calls.last['filters'], {
      'branch': [201, 202],
    });
    expect(filterValue('2 cabang..'), findsOneWidget);
    expect(find.byType(InputChip), findsNothing);
    await tester.tap(filterValue('2 cabang..'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus $longBranch'));
    await tester.pump();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(calls.last['filters'], {
      'branch': [201],
    });
    expect(find.textContaining('Palembang'), findsNothing);
    expect(filterValue('BOGOR'), findsOneWidget);
    await tester.tap(filterValue('BOGOR'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Semua Cabang'));
    await tester.pump();
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(3));
    expect(filterValue('BOGOR'), findsOneWidget);

    await tester.tap(filterValue('BOGOR'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Semua Cabang'));
    await tester.pump();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(calls.last.containsKey('filters'), isFalse);
    expect(calls.last['page'], 1);
    expect(find.textContaining('Palembang'), findsOneWidget);
  });
  testWidgets(
    'tagihan memuat per halaman, menampilkan total API, dan membuka ringkasan invoice',
    (tester) async {
      await initializeDateFormatting('id_ID');
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
      final cubit = _ReadyActiveCompanyCubit(fixtureScope);
      addTearDown(cubit.close);
      final requests = <Map<String, dynamic>>[];
      final service = BillingService(
        transactions: CustomerTransactions(
          client: MockClient((request) async {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            requests.add(body);
            final page = body['page'];
            if (page == 2 &&
                requests.where((call) => call['page'] == 2).length == 1) {
              return http.Response('Server unavailable', 503);
            }
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'level': body['level'],
                  'id': body['id'],
                  'transaction_type': 'sales_invoice',
                  if (page == 1)
                    'total_outstanding': body.containsKey('filters')
                        ? '135000'
                        : 175000,
                  'branches': [
                    {'branch_id': 56, 'city': 'Bogor'},
                  ],
                  'pagination': {
                    'page': page,
                    'has_next': page == 1,
                    'total_pages': 2,
                  },
                  'transactions': [
                    for (final number
                        in page == 1
                            ? List.generate(20, (index) => index + 1)
                            : [20, 21])
                      {
                        'name': 'INV-$number',
                        'transaction_no': 'INV-$number-BGR',
                        'branch_id': 56,
                        'city': 'Bogor',
                        'customer': 'PT Contoh',
                        'status': 'Unpaid',
                        'grand_total': 10000,
                        'outstanding_amount': 5000,
                      },
                  ],
                },
              }),
              200,
            );
          }),
        ),
      );
      await tester.pumpWidget(
        BlocProvider<ActiveCompanyCubit>.value(
          value: cubit,
          child: MaterialApp(home: BillingPage(service: service)),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests.single['transaction_type'], 'sales_invoice');
      expect(requests.single.containsKey('filters'), isFalse);
      expect(find.text('INV-1'), findsOneWidget);
      expect(find.text('TOTAL TAGIHAN'), findsOneWidget);
      expect(find.text('Rp 175.000'), findsOneWidget);
      await tester.tap(find.text('Semua Cabang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bogor'));
      await tester.pump();
      expect(find.byType(InputChip), findsOneWidget);
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(requests.last['filters'], {
        'branch': [56],
      });
      expect(find.text('Bogor'), findsOneWidget);
      expect(find.text('Rp 135.000'), findsOneWidget);
      expect(find.byType(InputChip), findsNothing);
      expect(requests.map((request) => request['page']), [1, 1]);

      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Coba Lagi'), 180);
      expect(requests.last, {...requests[1], 'page': 2});
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('INV-21'), 180);
      expect(requests.map((request) => request['page']), [1, 1, 2, 2]);
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('TOTAL TAGIHAN'), findsOneWidget);
      expect(find.text('Rp 135.000'), findsOneWidget);
      await tester.tap(find.text('INV-1'));
      await tester.pumpAndSettle();
      expect(find.text('Rincian Tagihan'), findsOneWidget);
      expect(find.text('PT Contoh'), findsOneWidget);
      expect(find.text('Rp 5.000'), findsOneWidget);
    },
  );
}

class _ReadyActiveCompanyCubit extends ActiveCompanyCubit {
  _ReadyActiveCompanyCubit(CustomerContext scope)
    : super(
        customerContextRepository: _ContextRepository(),
        ekapoinRepository: _NoopEkapoinRepository(),
      ) {
    select(scope);
  }
  void select(CustomerContext scope) {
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
