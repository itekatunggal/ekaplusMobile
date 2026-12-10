import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_document_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('tab dokumen menampilkan list dan halaman detail', (
    tester,
  ) async {
    final data = await SalesOrderService().loadOverview();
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
