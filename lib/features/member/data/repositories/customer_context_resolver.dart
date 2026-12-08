import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

abstract final class CustomerContextResolver {
  static List<CustomerContext> resolve({
    required List<Map<String, dynamic>> groups,
    required List<Map<String, dynamic>> memberships,
  }) {
    final all = <String, CustomerContext>{};
    final descendants = <String, Set<String>>{};

    for (final gp in groups) {
      final gpid = _int(gp['id']);
      final gcRows = _maps(gp['children']);
      final gpBcids = <int>{};
      final gpChildren = <String>{};
      for (final gc in gcRows) {
        final gcid = _int(gc['id']);
        final bcRows = _maps(gc['children']);
        final gcBcids = bcRows.map((row) => _int(row['id'])).toSet();
        gpBcids.addAll(gcBcids);
        gpChildren.add('gcid:$gcid');
        descendants['gcid:$gcid'] = {
          'gcid:$gcid',
          for (final id in gcBcids) 'bcid:$id',
        };
        all['gcid:$gcid'] = CustomerContext(
          refType: CustomerScopeType.gcid,
          refId: gcid,
          displayName: _text(gc['gc_name'], 'Perusahaan #$gcid'),
          gpid: gpid,
          gcid: gcid,
          parentGpid: gpid,
          branchCount: gcBcids.length,
          descendantBcids: gcBcids,
        );
        for (final bc in bcRows) {
          final bcid = _int(bc['id']);
          all['bcid:$bcid'] = CustomerContext(
            refType: CustomerScopeType.bcid,
            refId: bcid,
            displayName: _text(gc['gc_name'], 'Perusahaan #$gcid'),
            gpid: gpid,
            gcid: gcid,
            bcid: bcid,
            parentGpid: gpid,
            parentGcid: gcid,
            branchId: _nullableInt(bc['branch_id']),
            branchCustomerCode: _text(bc['name'], ''),
            branchName: _text(bc['branch_name'], ''),
            branchCity: _text(bc['branch_city'], ''),
            branchCount: 1,
            descendantBcids: {bcid},
          );
          descendants['bcid:$bcid'] = {'bcid:$bcid'};
        }
      }
      all['gpid:$gpid'] = CustomerContext(
        refType: CustomerScopeType.gpid,
        refId: gpid,
        displayName: _text(gp['gp_name'], 'Grup #$gpid'),
        gpid: gpid,
        companyCount: gcRows.length,
        branchCount: gpBcids.length,
        descendantBcids: gpBcids,
      );
      descendants['gpid:$gpid'] = {
        'gpid:$gpid',
        ...gpChildren,
        for (final id in gpBcids) 'bcid:$id',
      };
    }

    final allowed = <String>{};
    for (final membership in memberships) {
      if (!_active(membership['status'])) continue;
      final key = '${membership['ref_type']}:${_int(membership['ref_id'])}';
      allowed.addAll(descendants[key] ?? const <String>{});
    }
    final result = allowed
        .map((key) => all[key])
        .whereType<CustomerContext>()
        .toList();
    result.sort((a, b) {
      final group = (a.gpid ?? a.refId).compareTo(b.gpid ?? b.refId);
      if (group != 0) return group;
      if (a.refType == CustomerScopeType.gpid) return -1;
      if (b.refType == CustomerScopeType.gpid) return 1;
      final aCompany = a.gcid ?? a.parentGcid ?? a.refId;
      final bCompany = b.gcid ?? b.parentGcid ?? b.refId;
      final company = aCompany.compareTo(bCompany);
      if (company != 0) return company;
      if (a.refType == CustomerScopeType.gcid) return -1;
      if (b.refType == CustomerScopeType.gcid) return 1;
      final name = a.displayName.toLowerCase().compareTo(
        b.displayName.toLowerCase(),
      );
      return name != 0 ? name : a.refId.compareTo(b.refId);
    });
    return List.unmodifiable(result);
  }

  static bool _active(dynamic value) {
    final status = value?.toString().trim().toLowerCase() ?? '';
    return status == 'active' || status == 'approved';
  }

  static List<Map<String, dynamic>> _maps(dynamic value) => value is List
      ? value.map((row) => Map<String, dynamic>.from(row as Map)).toList()
      : const [];
  static int _int(dynamic value) =>
      value is num ? value.toInt() : int.parse(value.toString());
  static int? _nullableInt(dynamic value) => value == null
      ? null
      : value is num
      ? value.toInt()
      : int.tryParse(value.toString());
  static String _text(dynamic value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}
