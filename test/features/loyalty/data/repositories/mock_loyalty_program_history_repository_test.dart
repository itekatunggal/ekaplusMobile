import 'package:ekaplus_ekatunggal/features/loyalty/data/repositories/mock_loyalty_program_history_repository.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_program_history.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const repository = MockLoyaltyProgramHistoryRepository();

  const gp = CustomerContext(
    refType: CustomerScopeType.gpid,
    refId: 1001,
    displayName: 'Honda Group',
    gpid: 1001,
    descendantBcids: {101, 102, 103, 104, 105},
  );
  const gc = CustomerContext(
    refType: CustomerScopeType.gcid,
    refId: 2001,
    displayName: 'Honda Motor PT',
    gpid: 1001,
    gcid: 2001,
    descendantBcids: {101, 102},
  );
  const participatingBc = CustomerContext(
    refType: CustomerScopeType.bcid,
    refId: 101,
    displayName: 'Honda Motor PT - Bogor',
    gpid: 1001,
    gcid: 2001,
    bcid: 101,
    descendantBcids: {101},
  );
  const emptyBc = CustomerContext(
    refType: CustomerScopeType.bcid,
    refId: 105,
    displayName: 'DEMO-BC-105',
    gpid: 1001,
    gcid: 2003,
    bcid: 105,
    descendantBcids: {105},
  );

  test('GP melihat seluruh history program dari semua BC turunannya', () async {
    final result = await repository.getHistory(gp);

    expect(result.items, hasLength(8));
    expect(result.items.map((item) => item.bcid).toSet(), {101, 102, 103, 104});
    expect(result.participatingBranchCount, 4);
    expect(result.activeCount, 2);
  });

  test('GC hanya melihat history BC di bawah perusahaan tersebut', () async {
    final result = await repository.getHistory(gc);

    expect(result.items, hasLength(5));
    expect(result.items.every((item) => item.gcid == 2001), isTrue);
    expect(result.items.map((item) => item.bcid).toSet(), {101, 102});
  });

  test('BC hanya melihat history miliknya sendiri beserta detail', () async {
    final result = await repository.getHistory(participatingBc);

    expect(result.items, hasLength(3));
    expect(result.items.every((item) => item.bcid == 101), isTrue);
    final completed = result.items.firstWhere(
      (item) => item.status == LoyaltyProgramStatus.completed,
    );
    expect(completed.programCode, isNotEmpty);
    expect(completed.productCategories, isNotEmpty);
    expect(completed.milestones, isNotEmpty);
    expect(completed.timeline, isNotEmpty);
    expect(completed.terms, isNotEmpty);
  });

  test('BC tanpa partisipasi menghasilkan empty list yang valid', () async {
    final result = await repository.getHistory(emptyBc);

    expect(result.items, isEmpty);
    expect(result.totalEarnedPoint, 0);
  });
}
