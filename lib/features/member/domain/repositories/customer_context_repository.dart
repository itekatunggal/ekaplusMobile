import 'package:ekaplus_ekatunggal/features/member/domain/entities/active_member_company.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

class CustomerContextResult {
  const CustomerContextResult({
    required this.contexts,
    required this.companies,
  });

  final List<CustomerContext> contexts;
  final List<ActiveMemberCompany> companies;
}

abstract interface class CustomerContextRepository {
  bool get isDemo;
  String get dataMode;
  Future<CustomerContextResult> load();
}
