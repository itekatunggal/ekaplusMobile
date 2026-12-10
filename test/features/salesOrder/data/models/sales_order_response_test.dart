import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_item_detail_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('parses the sales order overview response including details', (
    tester,
  ) async {
    final data = await SalesOrderService().loadOverview();
    final order = data.orders.first;
    final detail = order.toDetailMap();
    final items = (detail['items'] as List).cast<Map<String, dynamic>>();
    final responseDetail = Map<String, dynamic>.from(
      items.first['responseDetail'] as Map,
    );
    final product = SalesOrderItemDetail.fromJson(responseDetail);

    expect(order.gpid, 1001);
    expect(order.companyId, 2001);
    expect(order.customerName, 'Honda Motor PT');
    expect(detail['customerPoNo'], 'PO-AMF-1118-01');
    expect(detail['status'], 'partially_delivered');
    expect(detail['paymentTermDays'], 30);
    expect(detail['shippingAddress'], contains('Bogor'));
    expect(detail['perDelivered'], 34);
    final partialDeliveries = (detail['deliveryNotes'] as List).cast<Map>();
    expect(partialDeliveries, hasLength(2));
    expect(partialDeliveries.last['document'], 'DN-2026-11-00452');
    expect(items, hasLength(3));
    expect(items.first['remainingQty'], 0);
    expect(items[1]['remainingQty'], 3);
    expect(items[2]['remainingQty'], 20);
    expect(product.deliveryNotes.single.document, 'DN-2026-11-00451');
    expect(product.item.itemName, 'High Pressure Laminate Natural Oak');

    final completed = data.orders.firstWhere(
      (item) => item.status == 'delivered',
    );
    final completedDetail = completed.toDetailMap();
    expect(
      data.orders.map((item) => item.toDetailMap()['paymentTermDays']).toSet(),
      {30},
    );
    final deliveries = (completedDetail['deliveryNotes'] as List).cast<Map>();
    final invoices = (completedDetail['salesInvoices'] as List).cast<Map>();
    final completedItems = (completedDetail['items'] as List).cast<Map>();
    expect(deliveries.single['recipientName'], 'Rina Siregar');
    expect(deliveries.single['trackingNumber'], 'ETM-MDN-20260123-118');
    expect(invoices, hasLength(2));
    expect(invoices.first['status'], 'Paid');
    expect(invoices.last['document'], 'INV-2026-01-00242');
    expect(
      invoices.fold<double>(
        0,
        (total, invoice) => total + (invoice['grandTotal'] as num).toDouble(),
      ),
      10000000,
    );
    expect(completedItems, hasLength(3));
    final secondProduct = SalesOrderItemDetail.fromJson(
      Map<String, dynamic>.from(completedItems[1]['responseDetail'] as Map),
    );
    expect(secondProduct.deliveryNotes.single.qty, 6);
    expect(secondProduct.salesInvoices.single.amount, 3000000);
  });
}
