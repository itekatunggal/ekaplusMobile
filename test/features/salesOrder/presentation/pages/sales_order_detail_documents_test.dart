import '../../fixture.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_detail_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_document_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('pesanan dari ringkasan tetap menampilkan empat tab', (
    tester,
  ) async {
    const customerName = 'ANUGERAH KARYA ASLINDO PT';
    final detail = SalesOrderDetail.fromJson({
      'name': 'SO-001',
      'customer_name': customerName,
      'transaction_date': '2026-12-29',
      'delivery_date': '2027-02-06',
      'po_no': 'PO-001',
      'po_date': '2026-12-29',
      'payment_terms_template': '90 Hari',
      'status': 'Completed',
      'per_delivered': 100,
      'per_billed': 75,
      'customer_address': 'Jl. Contoh, Pekanbaru',
    });
    await _pumpDetail(tester, {...detail.toDetailMap(), 'summaryOnly': true});

    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Rincian Barang'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Pengiriman'), findsOneWidget);
    expect(find.text('Invoice'), findsOneWidget);
    expect(find.text('Term 90 Hari'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Nama Customer'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Nama Customer')).maxLines, 1);
    expect(tester.widget<Text>(find.text(customerName)).maxLines, 1);
    expect(find.text('Target Pengiriman'), findsOneWidget);
    expect(find.text('6 Feb 2027'), findsOneWidget);
    expect(find.text('90 Hari'), findsOneWidget);
    expect(
      tester.getTopRight(find.text(customerName)).dx,
      tester.getTopRight(find.text('90 Hari')).dx,
    );
    expect(find.text('Customer PO'), findsNothing);
    expect(find.text('Tanggal PO'), findsNothing);
    expect(find.text('Pengiriman • Terkirim'), findsOneWidget);
    expect(find.text('Penagihan • Ditagihkan'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Alamat Pengiriman'), findsOneWidget);
    expect(find.text('Jl. Contoh, Pekanbaru'), findsOneWidget);

    await _selectTab(tester, 1);
    expect(find.text('Tidak ada produk pada filter ini.'), findsOneWidget);

    await _selectTab(tester, 2);
    expect(find.text('Belum ada pengiriman'), findsOneWidget);

    await _selectTab(tester, 3);
    expect(find.text('Belum ada invoice'), findsOneWidget);
  });

  testWidgets('tab dokumen menampilkan list dan halaman detail', (
    tester,
  ) async {
    final data = await fixtureService().loadOverview(fixtureScope);
    final partial = data.orders.firstWhere(
      (order) => order.status == 'partially_delivered',
    );

    final detail = partial.toDetailMap();
    final documents = (detail['deliveryNotes'] as List).cast<Map>();
    await _pumpDetail(tester, detail);
    await _selectTab(tester, 2);

    expect(find.text('DN-2026-11-00451'), findsOneWidget);
    expect(find.text('DN-2026-11-00452'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: SalesOrderDeliveryNoteDetailPage(
          document: Map<String, dynamic>.from(documents.last),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Detail Pengiriman'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('ETM-BGR-20261124-452'), findsOneWidget);

    final completed = data.orders.firstWhere(
      (order) => order.status == 'delivered',
    );

    final completedDetail = completed.toDetailMap();
    final invoices = (completedDetail['salesInvoices'] as List).cast<Map>();
    await _pumpDetail(tester, completedDetail);
    await _selectTab(tester, 3);

    expect(find.text('INV-2026-01-00241'), findsOneWidget);
    expect(find.text('INV-2026-01-00242'), findsOneWidget);
    expect(find.text('Tanggal Pembayaran'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: SalesOrderInvoiceDetailPage(
          document: Map<String, dynamic>.from(invoices.last),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Detail Invoice'), findsOneWidget);
    expect(find.text('Tanggal Pembayaran'), findsOneWidget);
    expect(find.text('Adhesive Contact Glue'), findsOneWidget);
  });
}

Future<void> _selectTab(WidgetTester tester, int index) async {
  final tabBar = tester.renderObject<RenderBox>(find.byType(TabBar));
  final origin = tabBar.localToGlobal(Offset.zero);
  await tester.tapAt(
    Offset(
      origin.dx + (tabBar.size.width * (index + .5) / 4),
      origin.dy + (tabBar.size.height / 2),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpDetail(
  WidgetTester tester,
  Map<String, dynamic> salesOrder,
) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(home: SalesOrderDetailPage(salesOrder: salesOrder)),
  );
  await tester.pump(const Duration(milliseconds: 400));
}
