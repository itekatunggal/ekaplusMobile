import 'dart:convert';

import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

class EkapoinRepositoryImpl implements EkapoinRepository {
  EkapoinRepositoryImpl({
    Future<Map<String, dynamic>> Function()? responseLoader,
  }) : _responseLoader = responseLoader ?? _loadLocalResponse;

  final Future<Map<String, dynamic>> Function() _responseLoader;
  final Map<String, EkapoinSnapshot> _cache = {};

  static Future<Map<String, dynamic>> _loadLocalResponse() =>
      DummyJsonLoader.object('loyalty_calculation.json');

  @override
  bool get isDemo => false;

  @override
  Future<EkapoinSnapshot> getSnapshot(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) async {
    final cached = _cache[scope.identity];
    if (!forceRefresh && cached != null) {
      return cached;
    }
    final response = await _responseLoader();
    final data = Map<String, dynamic>.from(response['data'] as Map);
    final calculation = Map<String, dynamic>.from(data['calculation'] as Map);
    final seen = <String, String>{};
    final activities = <LoyaltyPointActivity>[];
    final categoryTotals = <String, int>{};
    final sources = <LoyaltyCategorySource>[];

    for (final raw in data['activities'] as List) {
      final item = Map<String, dynamic>.from(raw as Map);
      final id = item['id'].toString();
      final canonical = jsonEncode(item);
      if (seen[id] case final previous?) {
        if (previous != canonical) {
          throw FormatException('Aktivitas duplikat konflik: $id');
        }
        continue;
      }
      seen[id] = canonical;
      final bcid = _int(item['bcid']);
      if (!scope.descendantBcids.contains(bcid)) continue;
      if (scope.gpid != null && _int(item['gpid']) != scope.gpid) {
        throw FormatException('Mapping GP tidak valid untuk $id');
      }
      if (scope.refType != CustomerScopeType.gpid &&
          scope.gcid != null &&
          _int(item['gcid']) != scope.gcid) {
        throw FormatException('Mapping GC tidak valid untuk $id');
      }
      final type = LoyaltyPointActivityType.values.byName(
        item['type'].toString(),
      );
      final point = _int(item['point']);
      final categoryPoints = Map<String, dynamic>.from(
        item['category_points'] as Map? ?? const {},
      ).map((key, value) => MapEntry(key, _int(value)));
      if (type == LoyaltyPointActivityType.earned &&
          categoryPoints.values.fold<int>(0, (sum, value) => sum + value) !=
              point) {
        throw FormatException('Jumlah kategori tidak sama dengan poin: $id');
      }
      final itemSources = (item['category_sources'] as List? ?? const [])
          .map((rawSource) {
            final source = Map<String, dynamic>.from(rawSource as Map);
            if (_int(source['bcid']) != bcid) {
              throw FormatException('Sumber kategori lintas BC: $id');
            }
            return LoyaltyCategorySource(
              category: source['account'].toString(),
              awardedPoint: _int(source['awarded_point']),
              bcid: bcid,
              branchCustomerCode: source['bc_ref'].toString(),
              branchId: _nullableInt(source['branch_id']),
              companyName: item['description']?.toString(),
            );
          })
          .toList(growable: false);
      if (type == LoyaltyPointActivityType.earned) {
        for (final entry in categoryPoints.entries) {
          categoryTotals.update(
            entry.key,
            (value) => value + entry.value,
            ifAbsent: () => entry.value,
          );
        }
        sources.addAll(itemSources);
      }
      activities.add(
        LoyaltyPointActivity(
          id: id,
          title: item['title'].toString(),
          description: item['description'].toString(),
          point: point,
          type: type,
          occurredAt: DateTime.tryParse(item['occurred_at'].toString()),
          categoryPoints: categoryPoints,
          gpid: _int(item['gpid']),
          gcid: _int(item['gcid']),
          bcid: bcid,
          branchId: _nullableInt(item['branch_id']),
          branchCustomerCode: item['bc_ref']?.toString(),
          categorySources: itemSources,
        ),
      );
    }
    activities.sort((a, b) {
      final date = (b.occurredAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.occurredAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      return date != 0 ? date : b.id.compareTo(a.id);
    });
    final earned = activities
        .where((item) => item.type == LoyaltyPointActivityType.earned)
        .fold<int>(0, (sum, item) => sum + item.point);
    final used = activities
        .where((item) => item.type == LoyaltyPointActivityType.used)
        .fold<int>(0, (sum, item) => sum + item.point);
    final available = earned - used;
    if (available < 0) throw const FormatException('Saldo poin negatif');
    final balance = LoyaltyBalance(
      totalPoint: earned,
      redeemedPoint: used,
      reservedPoint: 0,
      availablePoint: available,
      buckets: [
        LoyaltyPointBucket(
          earnedPoint: earned,
          usedPoint: used,
          reservedPoint: 0,
          availablePoint: available,
          validFrom: DateTime.tryParse(calculation['valid_from'].toString()),
          validTo: calculation['valid_to'] == null
              ? null
              : DateTime.tryParse(calculation['valid_to'].toString()),
          expired: calculation['expired'] == true,
          ready: calculation['ready'] == true,
        ),
      ],
    );
    final snapshot = EkapoinSnapshot(
      scope: scope,
      balance: balance,
      ledger: LoyaltyLedger(
        calculationId: _int(calculation['calculation_id']),
        calculationName: calculation['calculation_name'].toString(),
        earnedPoint: earned,
        periodName: calculation['period_name'].toString(),
        ready: calculation['ready'] == true,
        expired: calculation['expired'] == true,
        validFrom: DateTime.tryParse(calculation['valid_from'].toString()),
        validTo: calculation['valid_to'] == null
            ? null
            : DateTime.tryParse(calculation['valid_to'].toString()),
      ),
      activities: List.unmodifiable(activities),
      categoryPoints: Map.unmodifiable(categoryTotals),
      categorySources: List.unmodifiable(sources),
      fetchedAt: DateTime.now(),
      isDemo: false,
    );
    _cache[scope.identity] = snapshot;
    return snapshot;
  }

  @override
  Future<EkapoinHistoryPage> getHistory(
    CustomerContext scope, {
    int page = 1,
    int limit = 20,
  }) async {
    final items = (await getSnapshot(scope)).activities;
    final start = (page - 1) * limit;
    return EkapoinHistoryPage(
      items: start >= items.length
          ? const []
          : items.sublist(start, (start + limit).clamp(0, items.length)),
      total: items.length,
      page: page,
      limit: limit,
    );
  }

  @override
  void clearCache() => _cache.clear();

  static int _int(dynamic value) =>
      value is num ? value.toInt() : int.parse(value.toString());
  static int? _nullableInt(dynamic value) => value == null
      ? null
      : value is num
      ? value.toInt()
      : int.tryParse(value.toString());
}
