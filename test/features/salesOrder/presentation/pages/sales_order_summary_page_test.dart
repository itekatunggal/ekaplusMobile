import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/pages/billing_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_detail_service.dart';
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
  testWidgets('ringkasan dan barang dimuat dari ERP cabang pesanan', (
    tester,
  ) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final cubit = _ReadyActiveCompanyCubit(fixtureScope);
    addTearDown(cubit.close);
    const orderName = 'SO-2026-12-0141PKN';
    final erpResponse = File(
      'test/features/salesOrder/erp_sales_order_fixture.json',
    ).readAsStringSync();
    final documents =
        jsonDecode(
              File(
                'test/features/salesOrder/erp_related_documents_fixture.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final documentPaths = <List<String>>[];
    var failInvoiceList = true;
    var erpRequests = 0;
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              ...body,
              'grand_total': 5966250,
              'branches': [
                {'branch_id': 59, 'city': 'Pekanbaru'},
              ],
              'pagination': {'page': 1, 'has_next': false},
              'transactions': [
                {
                  'name': orderName,
                  'transaction_no': '$orderName-PKN',
                  'branch_id': 59,
                  'customer': 'ANUGERAH KARYA ASLINDO PT',
                  'grand_total': 1000,
                  'transaction_date': '2026-12-29',
                  'status': 'Completed',
                },
              ],
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/resource/branch/59') {
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'id': 59,
              'url': 'https://erp.example.com/',
              'token': 'erp-test',
            },
          }),
          200,
        );
      }
      expect(request.url.host, 'erp.example.com');
      final segments = request.url.pathSegments;
      if (segments[2] != 'Sales Order') {
        documentPaths.add(segments);
        expect(request.headers['Authorization'], 'token erp-test');
        final invoice = segments[2] == 'Sales Invoice';
        final detail =
            documents[invoice ? 'invoice' : 'deliveryNote']
                as Map<String, dynamic>;
        if (segments.length == 4) {
          expect(segments.last, detail['data']['name']);
          return http.Response(jsonEncode(detail), 200);
        }
        expect(jsonDecode(request.url.queryParameters['filters']!), [
          [
            '${segments[2]} Item',
            invoice ? 'sales_order' : 'against_sales_order',
            '=',
            orderName,
          ],
          ['docstatus', '=', 1],
        ]);
        expect(request.url.queryParameters['limit_start'], '0');
        if (invoice && failInvoiceList) {
          failInvoiceList = false;
          return http.Response('', 503);
        }
        final header = {...detail['data'] as Map<String, dynamic>}
          ..remove('items');
        return http.Response(
          jsonEncode({
            'data': [header],
          }),
          200,
        );
      }
      expect(request.url.pathSegments, [
        'api',
        'resource',
        'Sales Order',
        orderName,
      ]);
      expect(request.headers['Authorization'], 'token erp-test');
      if (++erpRequests == 1) return http.Response('', 503);
      if (erpRequests == 2) {
        final data = jsonDecode(erpResponse)['data'] as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'data': {
              ...data,
              'items': [null],
            },
          }),
          200,
        );
      }
      return http.Response(erpResponse, 200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      BlocProvider<ActiveCompanyCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: SalesOrderSummaryPage(
            service: CustomerTransactions(client: client),
            detailService: SalesOrderDetailService(client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(orderName));
    await tester.pumpAndSettle();
    expect(find.text('Detail pesanan gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Rincian Barang'));
    await tester.pumpAndSettle();
    expect(find.text('Rincian barang gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Rincian barang gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Semua (1)'), findsOneWidget);
    expect(find.text('Belum Terkirim (0)'), findsOneWidget);
    const product = 'HDP CT 7 MM HITAM 1.85X2.05 M';
    expect(find.text(product), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    expect(find.text('Jumlah: 150 LBR'), findsOneWidget);
    expect(find.text('Harga/unit: Rp39.775'), findsOneWidget);
    expect(find.text('Subtotal: Rp5.966.250'), findsOneWidget);
    expect(find.text('Sudah terkirim'), findsOneWidget);
    expect(documentPaths, isEmpty);
    expect(find.text('Rp5.966.250'), findsOneWidget);
    await tester.tap(find.text('Belum Terkirim (0)'));
    await tester.pumpAndSettle();
    expect(find.text(product), findsNothing);
    expect(find.text('Rp5.966.250'), findsOneWidget);
    await tester.tap(find.text('Semua (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(product));
    await tester.pumpAndSettle();
    expect(find.text('Detail Produk'), findsOneWidget);
    expect(documentPaths, isEmpty);
    await tester.tap(find.text('Pengiriman'));
    await tester.pumpAndSettle();
    expect(find.text('BBK-2026-12-ET-00043-1'), findsOneWidget);
    expect(find.text('150 LBR'), findsWidgets);
    expect(find.text('480 LBR'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ringkasan'));
    await tester.pumpAndSettle();
    expect(find.text('6 Feb 2027'), findsOneWidget);
    expect(find.text('90 Hari'), findsOneWidget);
    expect(find.text('Jl. Contoh, Pekanbaru'), findsOneWidget);
    expect(find.text('100%'), findsNWidgets(2));
    expect(erpRequests, 3);
    await tester.tap(find.text('Pengiriman'));
    await tester.pumpAndSettle();
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    final dn = find.text('BBK-2026-12-ET-00043-1');
    await tester.tap(dn);
    await tester.pumpAndSettle();
    expect(find.text('Kuantitas SO'), findsOneWidget);
    expect(find.text('150 LBR'), findsWidgets);
    expect(find.text('480 LBR'), findsNothing);
    expect(find.text('Barang SO lain'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(
      documentPaths.where((path) => path[2] == 'Delivery Note'),
      hasLength(2),
    );

    await tester.tap(find.text('Invoice'));
    await tester.pumpAndSettle();
    expect(find.text('Data invoice gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Jatuh tempo 29 Mar 2027'), findsOneWidget);
    expect(find.text('Rp 18.737.250'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.text('SJPKN-2026-12-ET-00043-1'));
    await tester.pumpAndSettle();
    expect(find.text('Subtotal barang SO'), findsOneWidget);
    expect(find.text('Belum lunas'), findsOneWidget);
    expect(find.text('Rp5.966.250'), findsWidgets);
    expect(find.text('Rp18.737.250'), findsNWidgets(2));
    expect(find.text('Barang SO lain'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rincian Barang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(product));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invoice'));
    await tester.pumpAndSettle();
    expect(find.text('SJPKN-2026-12-ET-00043-1'), findsOneWidget);
    expect(find.text('Delivery Note: BBK-2026-12-ET-00043-1'), findsOneWidget);
    expect(find.text('Rp5.966.250'), findsOneWidget);
    expect(
      documentPaths.where((path) => path[2] == 'Sales Invoice'),
      hasLength(3),
    );
    cubit.select(
      const CustomerContext(
        refType: CustomerScopeType.gpid,
        refId: 1002,
        displayName: 'Perusahaan lain',
        descendantBcids: {},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Perusahaan aktif sudah berubah.'), findsOneWidget);
    expect(find.text('SJPKN-2026-12-ET-00043-1'), findsNothing);
  });

  for (final invoice in [false, true]) {
    testWidgets(
      'Daftar ${invoice ? "tagihan" : "pesanan"} pendek otomatis memuat halaman berikutnya dan shimmer detail',
      (tester) async {
        await initializeDateFormatting('id_ID');
        await tester.binding.setSurfaceSize(const Size(420, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
        final cubit = _ReadyActiveCompanyCubit(fixtureScope);
        addTearDown(cubit.close);
        final requests = <int>[];
        final pageGate = Completer<void>();
        final detailGate = Completer<void>();
        final client = MockClient((request) async {
          if (request.method == 'GET') {
            await detailGate.future;
            return http.Response('', 403);
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final page = body['page'] as int;
          requests.add(page);
          if (page == 2) await pageGate.future;
          // The first response for page 2 repeats page 1 with has_next=true.
          final id = requests.length == 2 ? 1 : page;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                ...body,
                'grand_total': 5000,
                'branches': [
                  {'branch_id': 59, 'city': 'Pekanbaru'},
                ],
                'pagination': {'page': page, 'has_next': page < 3},
                'transactions': [
                  {
                    'name': 'TEST-$id',
                    'transaction_no': 'TEST-$id-PKN',
                    'customer': 'Customer',
                    'branch_id': 59,
                    'grand_total': 1000,
                    'outstanding_amount': 500,
                    'status': invoice ? 'Unpaid' : 'Completed',
                  },
                ],
              },
            }),
            200,
          );
        });
        final service = CustomerTransactions(client: client);
        await tester.pumpWidget(
          BlocProvider<ActiveCompanyCubit>.value(
            value: cubit,
            child: MaterialApp(
              home: invoice
                  ? BillingPage(service: BillingService(transactions: service))
                  : SalesOrderSummaryPage(
                      service: service,
                      detailService: SalesOrderDetailService(client: client),
                    ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(requests, [1, 2]);
        expect(find.byType(Shimmer), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        pageGate.complete();
        await tester.pumpAndSettle();
        expect(requests, [1, 2]);
        expect(find.byType(Shimmer), findsNothing);
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();
        expect(requests, [1, 2, 2, 3]);
        expect(find.text('TEST-3'), findsOneWidget);
        expect(find.byType(Shimmer), findsNothing);
        await tester.tap(find.text('TEST-1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(Shimmer), findsWidgets);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        detailGate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(Shimmer), findsNothing);
      },
    );
  }

  for (final match in [true, false]) {
    testWidgets('Pengiriman & Tagihan difilter API, cocok: $match', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(425, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
      final cubit = _ReadyActiveCompanyCubit(fixtureScope);
      addTearDown(cubit.close);
      final requests = <Map<String, dynamic>>[];
      final gate = Completer<void>();
      final client = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final page = body['page'] as int;
        requests.add(body);
        final filtered = body['erp_query']['filters'] != null;
        if (filtered) await gate.future;
        final count = filtered ? (match ? 1 : 0) : 20;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              ...body,
              'grand_total': filtered ? (match ? 2000 : 0) : 29987687742.5,
              'branches': [
                {'branch_id': 56, 'city': 'Bogor'},
              ],
              'pagination': {
                'page': page,
                'has_next': filtered ? match && page == 1 : true,
                if (filtered) 'total_pages': match ? 2 : 0,
              },
              'transactions': [
                for (var i = 0; i < count; i++)
                  {
                    'name': 'SO-$page-$i',
                    'transaction_no': 'SO-$page-$i-BGR',
                    'branch_id': 56,
                    'grand_total': 1000,
                    'status': filtered ? 'To Deliver and Bill' : 'Completed',
                  },
              ],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        BlocProvider<ActiveCompanyCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: SalesOrderSummaryPage(
              service: CustomerTransactions(client: client),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(requests.first['erp_query'], contains('or_filters'));
      await tester.tap(find.text('Semua Status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pengiriman & Tagihan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(requests, hasLength(2));
      expect(requests.last, {
        ...requests.first,
        'page': 1,
        'erp_query': {
          'filters': [
            ['status', '=', 'To Deliver and Bill'],
          ],
        },
      });
      expect(find.byType(AppSkeletonCard), findsWidgets);
      expect(find.text('Pesanan tidak ditemukan'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(requests, hasLength(match ? 3 : 2));
      if (match) expect(requests.last, {...requests[1], 'page': 2});
      expect(find.byType(Shimmer), findsNothing);
      expect(find.text(match ? 'Rp 2.000' : 'Rp 0'), findsOneWidget);
      expect(
        find.text(match ? 'SO-2-0' : 'Pesanan tidak ditemukan'),
        findsOneWidget,
      );
      await tester.tap(find.text('Pengiriman & Tagihan').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua Status'));
      await tester.pumpAndSettle();
      expect(requests.last, requests.first);
      expect(find.text('Rp 29.987.687.742,5'), findsOneWidget);
    });
  }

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
    'tagihan memuat per halaman dan membuka detail invoice dengan empat tab',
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
            if (request.method == 'GET') {
              if (request.url.path == '/api/resource/branch/56') {
                return http.Response(
                  jsonEncode({
                    'status': 'success',
                    'data': {
                      'id': 56,
                      'url': 'https://bogor.example.com',
                      'token': 'test',
                    },
                  }),
                  200,
                );
              }
              if (request.url.pathSegments[2] == 'Payment Entry') {
                return http.Response('{"data":[]}', 200);
              }
              expect(request.url.pathSegments, [
                'api',
                'resource',
                'Sales Invoice',
                'INV-1',
              ]);
              return http.Response(
                jsonEncode({
                  'data': {
                    'name': 'INV-1',
                    'customer': 'PT Contoh',
                    'docstatus': 1,
                    'currency': 'IDR',
                    'status': 'Unpaid',
                    'grand_total': 10000,
                    'outstanding_amount': 5000,
                    'items': [],
                  },
                }),
                200,
              );
            }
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
      final activeQuery = {
        'filters': [
          [
            'status',
            'in',
            ['Overdue', 'Unpaid', 'Partly Paid'],
          ],
        ],
      };
      expect(requests.single['erp_query'], activeQuery);
      expect(find.text('Tagihan Aktif'), findsOneWidget);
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
      expect(requests.last['erp_query'], activeQuery);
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
      expect(find.text('Rp 5.000'), findsWidgets);
      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.text('Informasi Tagihan'), findsOneWidget);

      await tester.tap(find.text('Item'));
      await tester.pumpAndSettle();
      expect(find.text('Rincian barang tidak tersedia.'), findsOneWidget);

      await tester.tap(find.text('Pembayaran'));
      await tester.pumpAndSettle();
      expect(find.text('Jadwal pembayaran tidak tersedia.'), findsOneWidget);

      await tester.tap(find.text('Dokumen'));
      await tester.pumpAndSettle();
      expect(
        find.text('Tidak ada Payment Entry Receive terkait.'),
        findsOneWidget,
      );
      expect(requests.map((request) => request['page']), [1, 1, 2, 2]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tagihan Aktif'));
      await tester.pumpAndSettle();
      expect(find.text('Retur'), findsOneWidget);
      expect(find.text('Nota Kredit diterbitkan'), findsOneWidget);
      await tester.tap(find.text('Lunas'));
      await tester.pumpAndSettle();
      expect(requests.last, {
        ...requests[1],
        'erp_query': {
          'filters': [
            ['status', '=', 'Paid'],
          ],
        },
      });
      await tester.tap(find.text('Lunas').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua Status'));
      await tester.pumpAndSettle();
      expect(requests.last['erp_query']['or_filters'].last, [
        'status',
        'in',
        CustomerTransactionType.salesInvoice.statuses,
      ]);
      await tester.tap(find.text('INV-1'));
      await tester.pumpAndSettle();
      cubit.select(fixtureScope);
      await tester.pumpAndSettle();
      expect(find.text('Perusahaan aktif sudah berubah.'), findsOneWidget);
      expect(find.text('INV-1'), findsNothing);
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
