import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/customer_service/domain/entities/customer_service_submission.dart';

class MockCustomerServiceRepository {
  Future<List<CustomerServiceSubmission>> getSubmissions() async =>
      (await DummyJsonLoader.rows(
        'customer_service.json',
      )).map(CustomerServiceSubmission.fromJson).toList(growable: false);

  Future<CustomerServiceSubmission?> getSubmissionById(String id) async {
    for (final item in await getSubmissions()) {
      if (item.id == id) return item;
    }
    return null;
  }
}
