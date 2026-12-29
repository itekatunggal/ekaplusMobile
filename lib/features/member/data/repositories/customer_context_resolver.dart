import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

abstract final class CustomerContextResolver {
  static List<CustomerContext> resolve(List<Object?> items) {
    final contexts = <String, CustomerContext>{};
    for (final item in items) {
      for (final context in _readNode(item)) {
        contexts.putIfAbsent(context.identity, () => context);
      }
    }
    return List.unmodifiable(contexts.values);
  }

  static List<CustomerContext> _readNode(
    Object? item, {
    CustomerScopeType? parentType,
    int? gpid,
    int? gcid,
  }) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('Item perusahaan aktif tidak valid');
    }
    final type = switch (item['level']) {
      'nbid' => CustomerScopeType.nbid,
      'gpid' => CustomerScopeType.gpid,
      'gcid' => CustomerScopeType.gcid,
      'bcid' => CustomerScopeType.bcid,
      _ => throw const FormatException('Level perusahaan aktif tidak valid'),
    };
    if (parentType != null && type.index <= parentType.index) {
      throw const FormatException('Hierarki perusahaan aktif tidak valid');
    }

    final id = int.tryParse(item['id'].toString());
    final name = item['name'];
    final children = item['children'];
    if (id == null || id <= 0 || name is! String || children is! List) {
      throw const FormatException('Data perusahaan aktif tidak valid');
    }

    final groupId = type == CustomerScopeType.gpid ? id : gpid;
    final companyId = type == CustomerScopeType.gcid ? id : gcid;
    final descendants = [
      for (final child in children)
        ..._readNode(child, parentType: type, gpid: groupId, gcid: companyId),
    ];
    final isBranch = type == CustomerScopeType.bcid;
    final bcids = {
      if (isBranch) id,
      for (final context in descendants)
        if (context.bcid case final bcid?) bcid,
    };

    return [
      CustomerContext(
        refType: type,
        refId: id,
        displayName: name,
        descendantBcids: Set.unmodifiable(bcids),
        gpid: groupId,
        gcid: companyId,
        bcid: isBranch ? id : null,
        parentGpid: gpid,
        parentGcid: gcid,
        branchCustomerCode: isBranch ? item['code']?.toString() : null,
        companyCount: type == CustomerScopeType.gpid
            ? descendants
                  .where((context) => context.refType == CustomerScopeType.gcid)
                  .length
            : 0,
        branchCount: bcids.length,
      ),
      ...descendants,
    ];
  }
}
