import 'package:ekaplus_ekatunggal/features/member/data/repositories/customer_context_resolver.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tree = <Map<String, dynamic>>[
    {
      'id': 1,
      'gp_name': 'GP',
      'children': [
        {
          'id': 10,
          'gc_name': 'GC A',
          'children': [
            {'id': 100, 'name': 'BC-100', 'branch_city': 'Bogor'},
            {'id': 101, 'name': 'BC-101', 'branch_city': 'Medan'},
          ],
        },
        {
          'id': 11,
          'gc_name': 'GC B',
          'children': [
            {'id': 102, 'name': 'BC-102', 'branch_city': 'Solo'},
          ],
        },
      ],
    },
  ];

  test('GP membership grants GP and every descendant exactly once', () {
    final result = CustomerContextResolver.resolve(
      groups: tree,
      memberships: [
        {'ref_type': 'gpid', 'ref_id': 1, 'status': 'Active'},
        {'ref_type': 'gcid', 'ref_id': 10, 'status': 'Approved'},
      ],
    );
    expect(result.map((item) => item.identity).toSet(), {
      'gpid:1',
      'gcid:10',
      'gcid:11',
      'bcid:100',
      'bcid:101',
      'bcid:102',
    });
    expect(result.where((item) => item.identity == 'bcid:100'), hasLength(1));
  });

  test('GC membership never escalates to GP or sibling GC', () {
    final result = CustomerContextResolver.resolve(
      groups: tree,
      memberships: [
        {'ref_type': 'gcid', 'ref_id': 10, 'status': 'Active'},
      ],
    );
    expect(result.map((item) => item.identity), [
      'gcid:10',
      'bcid:100',
      'bcid:101',
    ]);
  });

  test(
    'BC membership grants only that BC and inactive membership grants none',
    () {
      final bc = CustomerContextResolver.resolve(
        groups: tree,
        memberships: [
          {'ref_type': 'bcid', 'ref_id': 100, 'status': 'Active'},
        ],
      );
      expect(bc.single.refType, CustomerScopeType.bcid);
      final inactive = CustomerContextResolver.resolve(
        groups: tree,
        memberships: [
          {'ref_type': 'gpid', 'ref_id': 1, 'status': 'Revoked'},
        ],
      );
      expect(inactive, isEmpty);
    },
  );
}
