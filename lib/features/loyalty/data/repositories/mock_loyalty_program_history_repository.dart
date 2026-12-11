import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/data/models/loyalty_program_history_model.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/loyalty_program_history_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

class MockLoyaltyProgramHistoryRepository
    implements LoyaltyProgramHistoryRepository {
  const MockLoyaltyProgramHistoryRepository({
    this.delay = const Duration(milliseconds: 250),
  });

  final Duration delay;

  @override
  bool get isDemo => true;

  @override
  Future<LoyaltyProgramHistoryResult> getHistory(CustomerContext scope) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final envelope = await DummyJsonLoader.object(
      'loyalty_program_history.json',
    );
    final rows = (envelope['data'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .map(LoyaltyProgramHistoryModel.fromJson)
        .where((item) => scope.descendantBcids.contains(item.bcid))
        .toList(growable: false);

    for (final item in rows) {
      if (scope.gpid != null && item.gpid != scope.gpid) {
        throw FormatException('Program ${item.participationId} lintas GP.');
      }
      if (scope.refType != CustomerScopeType.gpid &&
          scope.gcid != null &&
          item.gcid != scope.gcid) {
        throw FormatException('Program ${item.participationId} lintas GC.');
      }
    }
    rows.sort((a, b) => b.startAt.compareTo(a.startAt));
    return LoyaltyProgramHistoryResult(
      scope: scope,
      items: List.unmodifiable(rows),
    );
  }
}
