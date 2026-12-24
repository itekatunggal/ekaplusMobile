import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

class EkapoinSnapshot {
  const EkapoinSnapshot({
    required this.scope,
    required this.balance,
    required this.ledger,
    required this.activities,
    required this.categoryPoints,
    required this.categorySources,
    required this.fetchedAt,
    required this.isDemo,
  });

  final CustomerContext scope;
  final LoyaltyBalance balance;
  final LoyaltyLedger ledger;
  final List<LoyaltyPointActivity> activities;
  final Map<String, int> categoryPoints;
  final List<LoyaltyCategorySource> categorySources;
  final DateTime fetchedAt;
  final bool isDemo;
}

class EkapoinHistoryPage {
  const EkapoinHistoryPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });
  final List<LoyaltyPointActivity> items;
  final int total;
  final int page;
  final int limit;
}

abstract interface class EkapoinRepository {
  bool get isDemo;
  Future<LoyaltyBalance> getBalance(
    CustomerContext scope, {
    bool forceRefresh = false,
  });

  Future<EkapoinSnapshot> getSnapshot(
    CustomerContext scope, {
    bool forceRefresh = false,
  });
  Future<EkapoinHistoryPage> getHistory(
    CustomerContext scope, {
    int page = 1,
    int limit = 20,
  });
  void clearCache();
}
