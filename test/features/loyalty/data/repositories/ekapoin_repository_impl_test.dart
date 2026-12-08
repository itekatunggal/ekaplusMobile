import 'package:ekaplus_ekatunggal/features/loyalty/data/repositories/ekapoin_repository_impl.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = EkapoinRepositoryImpl();

  CustomerContext scope(
    CustomerScopeType type,
    int id,
    Set<int> bcids, {
    int? gpid = 1001,
    int? gcid,
  }) => CustomerContext(
    refType: type,
    refId: id,
    displayName: 'Scope $id',
    descendantBcids: bcids,
    gpid: gpid,
    gcid: gcid,
    bcid: type == CustomerScopeType.bcid ? id : null,
  );

  test(
    'aggregates GP, GC, and BC balances and categories from atomic rows',
    () async {
      final gp = await repository.getSnapshot(
        scope(CustomerScopeType.gpid, 1001, {101, 102, 103, 104}),
      );
      expect(gp.balance.availablePoint, 350);
      expect(gp.categoryPoints, {
        'Kawat': 160,
        'Busa': 90,
        'Plastik': 70,
        'Aksesoris': 30,
      });

      final gc = await repository.getSnapshot(
        scope(CustomerScopeType.gcid, 2001, {101, 102}, gcid: 2001),
      );
      expect(gc.balance.availablePoint, 150);
      expect(gc.activities.map((item) => item.bcid).toSet(), {101, 102});

      final bc = await repository.getSnapshot(
        scope(CustomerScopeType.bcid, 101, {101}, gcid: 2001),
      );
      expect(bc.balance.availablePoint, 100);
      expect(bc.categoryPoints, {'Kawat': 60, 'Busa': 40});
    },
  );

  test('history is scoped, sorted, paginated, and keeps full total', () async {
    final gpScope = scope(CustomerScopeType.gpid, 1001, {101, 102, 103, 104});
    final first = await repository.getHistory(gpScope, page: 1, limit: 2);
    final second = await repository.getHistory(gpScope, page: 2, limit: 2);
    expect(first.total, 4);
    expect(second.total, 4);
    expect(first.items.map((item) => item.id), ['EP-004', 'EP-003']);
    expect(second.items.map((item) => item.id), ['EP-002', 'EP-001']);
  });

  test('rejects parent mapping leaks and conflicting duplicate IDs', () async {
    await expectLater(
      repository.getSnapshot(
        scope(CustomerScopeType.gcid, 2001, {103}, gcid: 2001),
        forceRefresh: true,
      ),
      throwsA(isA<FormatException>()),
    );

    final conflicting = EkapoinRepositoryImpl(
      responseLoader: () async => {
        'data': {
          'calculation': {
            'calculation_id': 1,
            'calculation_name': 'C',
            'period_name': 'P',
            'ready': true,
            'expired': false,
            'valid_from': '2026-01-01',
            'valid_to': null,
          },
          'activities': [_activity('same', 10), _activity('same', 20)],
        },
      },
    );
    await expectLater(
      conflicting.getSnapshot(
        scope(CustomerScopeType.bcid, 101, {101}, gcid: 2001),
      ),
      throwsA(isA<FormatException>()),
    );
  });
}

Map<String, dynamic> _activity(String id, int point) => {
  'id': id,
  'calculation_id': 1,
  'gpid': 1001,
  'gcid': 2001,
  'bcid': 101,
  'bc_ref': 'BC-101',
  'branch_id': 1,
  'type': 'earned',
  'title': 'Earned',
  'description': 'BC 101',
  'point': point,
  'occurred_at': '2026-01-01',
  'category_points': {'Kawat': point},
  'category_sources': [
    {
      'account': 'Kawat',
      'awarded_point': point,
      'branch_id': 1,
      'bcid': 101,
      'bc_ref': 'BC-101',
    },
  ],
};
