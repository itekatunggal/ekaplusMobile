import '../../payment_fixture.dart' as fixture;
import 'dart:convert';
import 'dart:io';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/pages/billing_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('rincian tagihan muat di layar sempit dengan teks diperbesar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    FlutterSecureStorage.setMockInitialValues({'auth_token': 'session-test'});
    final company = _Company();
    final fixture = File(
      'test/features/billing/invoice_00044.json',
    ).readAsStringSync();
    var calls = 0;
    final service = BillingService(
      transactions: CustomerTransactions(
        client: MockClient((request) async {
          if (request.url.path == '/api/resource/branch/59') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'id': 59,
                  'city': 'Pekanbaru',
                  'url': 'https://erp.example.com',
                  'token': 'erp-test',
                },
              }),
              200,
            );
          }
          if (request.url.pathSegments[2] == 'Payment Entry') {
            return http.Response('{"data":[]}', 200);
          }
          expect(request.headers['Authorization'], 'token erp-test');
          expect(request.url.pathSegments.last, 'SJPKN-2026-12-ET-00044');
          calls++;
          return http.Response(fixture, 200);
        }),
      ),
    );
    final invoice = BillingInvoice.fromJson({
      'transaction_no': '0044',
      'name': 'SJPKN-2026-12-ET-00044',
      'branch_id': 59,
      'customer': 'ANUGERAH KARYA ASLINDO PT',
      'posting_date': '2026-12-30',
      'due_date': '2027-03-30',
      'status': 'Unpaid',
      'grand_total': 11610000,
      'outstanding_amount': 11610000,
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: BillingDetailPage(
          invoice: invoice,
          service: service,
          company: company,
          scope: company.state,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informasi Tagihan'), findsOneWidget);
    expect(find.text('Sisa 100%').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final (tab, message) in [
      ('Item', '300 LBR \u00d7 Rp 38.700'),
      ('Pembayaran', '90 Hari'),
      ('Dokumen', 'SO-2026-12-0125PKN-1'),
    ]) {
      await tester.tap(find.widgetWithText(Tab, tab));
      await tester.pumpAndSettle();
      expect(calls, 1);
      if (tab == 'Item') {
        expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
      }
      expect(find.text(message), findsOneWidget);
      if (tab == 'Dokumen') {
        await tester.drag(find.text(message), const Offset(0, -160));
        await tester.pumpAndSettle();
        expect(find.text('BBK-2026-12-ET-00044'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('retry, refresh and open both linked ERP documents', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1050));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test'});
    final company = _Company();
    final related = jsonDecode(
      File(
        'test/features/salesOrder/erp_related_documents_fixture.json',
      ).readAsStringSync(),
    );
    final order = File(
      'test/features/salesOrder/erp_sales_order_fixture.json',
    ).readAsStringSync();
    final data = related['invoice']['data'] as Map<String, dynamic>;
    final invoice = BillingInvoice.fromJson({
      ...data,
      'transaction_no': 'display',
      'branch_id': 59,
    });
    var attempts = 0;
    final service = BillingService(
      transactions: CustomerTransactions(
        client: MockClient((request) async {
          final path = request.url.pathSegments;
          if (path[2] == 'branch') {
            expect(path.last, '59');
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'id': 59,
                  'url': 'https://erp.example.com',
                  'token': 'test',
                },
              }),
              200,
            );
          }
          expect(request.url.host, 'erp.example.com');
          switch (path[2]) {
            case 'Payment Entry':
              return http.Response('{"data":[]}', 200);
            case 'Sales Order':
              expect(path.last, 'SO-2026-12-0141PKN');
              return http.Response(order, 200);
            case 'Delivery Note':
              expect(path.last, 'BBK-2026-12-ET-00043-1');
              return http.Response(jsonEncode(related['deliveryNote']), 200);
            default:
              expect(path.last, data['name']);
              attempts++;
              if (attempts == 1) return http.Response('', 404);
              if (attempts == 3) return http.Response('', 503);
              return http.Response(
                jsonEncode({
                  'data': {...data, if (attempts > 3) 'outstanding_amount': 0},
                }),
                200,
              );
          }
        }),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BillingDetailPage(
          invoice: invoice,
          service: service,
          company: company,
          scope: company.state,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tagihan tidak ditemukan.'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Sisa 100%'), findsOneWidget);
    for (final percent in [100, 0]) {
      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator).first,
      );
      await indicator.onRefresh();
      await tester.pumpAndSettle();
      expect(find.text('Sisa $percent%'), findsOneWidget);
    }
    await tester.tap(find.text('Item'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.inventory_2_outlined), findsNWidgets(2));
    await tester.tap(find.text('Dokumen'));
    await tester.pumpAndSettle();
    for (final (name, title) in [
      ('SO-2026-12-0141PKN', 'Detail Sales Order'),
      ('BBK-2026-12-ET-00043-1', 'Detail Pengiriman'),
    ]) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text(name), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(attempts, 4);
  });
  testWidgets('Payment Entry loads lazily, retries, shares tabs and refreshes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test'});
    var lists = 0;
    final company = _Company();
    final service = BillingService(
      transactions: CustomerTransactions(
        client: MockClient((request) async {
          final path = request.url.pathSegments;
          if (path[2] == 'branch') {
            return http.Response(
              '{"status":"success","data":{"id":59,"url":"https://erp.example.com","token":"test"}}',
              200,
            );
          }
          if (path[2] == 'Sales Invoice') {
            return http.Response(jsonEncode({'data': fixture.document}), 200);
          }
          if (path.length == 3) {
            lists++;
            if (lists == 1) return http.Response('', 403);
            return http.Response(
              jsonEncode({
                'data': lists == 2
                    ? [
                        {'name': fixture.pr},
                      ]
                    : [],
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'data': fixture.payment}), 200);
        }),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BillingDetailPage(
          invoice: BillingInvoice.fromJson(fixture.document),
          service: service,
          company: company,
          scope: company.state,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tab(String title) async {
      await tester.tap(find.widgetWithText(Tab, title));
      await tester.pumpAndSettle();
    }

    expect(lists, 0);
    expect(find.text('Alokasi Payment Entry'), findsOneWidget);
    await tab('Pembayaran');
    expect(find.text('Akses Payment Entry ditolak.'), findsOneWidget);
    expect(find.text('Rp 0'), findsNothing);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Penyelesaian Tagihan'), findsOneWidget);
    expect(find.text(fixture.pr), findsOneWidget);
    expect(find.text('Kontra'), findsOneWidget);
    expect(find.text('29 Des 2026'), findsOneWidget);
    expect(find.text('Tercatat'), findsOneWidget);
    expect(find.text('Rp 5.750.000'), findsNWidgets(2));
    expect(find.text('Rp 15.740.000'), findsNothing);
    expect(find.text('Rp 1.250.000'), findsOneWidget);
    await tab('Dokumen');
    expect(find.text(fixture.pr), findsOneWidget);
    await tab('Ringkasan');
    expect(lists, 2);
    expect(find.text('Rp 5.750.000'), findsOneWidget);
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator).first)
        .onRefresh();
    await tester.pumpAndSettle();
    expect(lists, 3);
    expect(find.text('Rp 0'), findsOneWidget);
    await tab('Pembayaran');
    expect(
      find.text('Tidak ada Payment Entry Receive terkait.'),
      findsOneWidget,
    );
    expect(find.text(fixture.pr), findsNothing);
    expect(lists, 3);
  });
}

class _Company implements ActiveCompanyCubit {
  @override
  final ActiveCompanyReady state = const ActiveCompanyReady(
    companies: [],
    activeCompany: null,
    activeBcid: null,
  );
  @override
  bool get isClosed => false;
  @override
  Stream<ActiveCompanyState> get stream => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
