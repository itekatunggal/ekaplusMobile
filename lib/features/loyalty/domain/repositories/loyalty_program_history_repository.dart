import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_program_history.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

class LoyaltyProgramHistoryResult {
  const LoyaltyProgramHistoryResult({required this.scope, required this.items});

  final CustomerContext scope;
  final List<LoyaltyProgramHistoryItem> items;

  int get activeCount =>
      items.where((item) => item.status == LoyaltyProgramStatus.active).length;
  int get completedCount => items
      .where((item) => item.status == LoyaltyProgramStatus.completed)
      .length;
  int get totalEarnedPoint =>
      items.fold(0, (total, item) => total + item.earnedPoint);
  int get participatingBranchCount =>
      items.map((item) => item.bcid).toSet().length;
}

abstract interface class LoyaltyProgramHistoryRepository {
  bool get isDemo;
  Future<LoyaltyProgramHistoryResult> getHistory(CustomerContext scope);
}
