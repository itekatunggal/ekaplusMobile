import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';

class BillingService {
  Future<BillingOverviewData> loadOverview() async {
    final response = await DummyJsonLoader.object('billing.json');
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Invalid billing response');
    }
    final asOfDate = DateTime.tryParse(data['as_of_date']?.toString() ?? '');
    if (asOfDate == null) {
      throw const FormatException('Invalid billing as_of_date');
    }
    final rows = data['invoices'] as List? ?? const [];
    return BillingOverviewData(
      asOfDate: asOfDate,
      currency: data['currency']?.toString() ?? 'IDR',
      invoices: rows
          .whereType<Map>()
          .map((row) => BillingInvoice.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
    );
  }
}
