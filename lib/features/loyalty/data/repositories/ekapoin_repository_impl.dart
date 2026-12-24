import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

class EkapoinRepositoryImpl implements EkapoinRepository {
  EkapoinRepositoryImpl(this._service);

  final LoyaltyService _service;
  final _balances = <String, Future<LoyaltyBalance>>{};

  @override
  bool get isDemo => false;

  @override
  Future<LoyaltyBalance> getBalance(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) async {
    final bcid = _branchCode(scope);
    final existing = _balances[bcid];
    if (!forceRefresh && existing != null) return existing;

    final request = _service.getBalance(bcid);
    _balances[bcid] = request;
    try {
      return await request;
    } catch (_) {
      if (identical(_balances[bcid], request)) _balances.remove(bcid);
      rethrow;
    }
  }

  @override
  Future<EkapoinSnapshot> getSnapshot(
    CustomerContext scope, {
    bool forceRefresh = false,
  }) async {
    final bcid = _branchCode(scope);
    final (balance, earnings, redemptions) = await (
      getBalance(scope, forceRefresh: forceRefresh),
      _service.getEarnings(bcid),
      _service.getHistory(bcid, limit: 100),
    ).wait;
    final activeBuckets =
        balance.buckets
            .where((bucket) => bucket.ready && !bucket.expired)
            .toList()
          ..sort(
            (first, second) => (second.validFrom?.millisecondsSinceEpoch ?? 0)
                .compareTo(first.validFrom?.millisecondsSinceEpoch ?? 0),
          );
    final current = activeBuckets.firstOrNull;
    final categoryPoints = <String, int>{};
    for (final row in earnings.rows.where((row) => row.awardedPoint > 0)) {
      categoryPoints.update(
        row.category,
        (points) => points + row.awardedPoint,
        ifAbsent: () => row.awardedPoint,
      );
    }

    final activities =
        [
          if (earnings.totalPoint > 0)
            LoyaltyPointActivity(
              id: 'earned-${earnings.periodName}',
              title: 'Poin dari pembelian',
              description: earnings.periodName,
              point: earnings.totalPoint,
              type: LoyaltyPointActivityType.earned,
              occurredAt: current?.validFrom,
              categoryPoints: Map.unmodifiable(categoryPoints),
            ),
          for (final redemption in redemptions)
            if (redemption.status == LoyaltyRedemptionStatus.approved &&
                redemption.pointUsed > 0)
              LoyaltyPointActivity(
                id: 'used-${redemption.id}',
                title: redemption.rewardName,
                description: 'Penggunaan poin',
                point: redemption.pointUsed,
                type: LoyaltyPointActivityType.used,
                occurredAt: redemption.completedAt ?? redemption.createdAt,
              ),
        ]..sort(
          (first, second) => (second.occurredAt?.millisecondsSinceEpoch ?? 0)
              .compareTo(first.occurredAt?.millisecondsSinceEpoch ?? 0),
        );

    return EkapoinSnapshot(
      scope: scope,
      balance: balance,
      ledger: LoyaltyLedger(
        calculationId: earnings.rows.firstOrNull?.calculationId ?? 0,
        calculationName: '',
        earnedPoint: earnings.totalPoint,
        periodName: earnings.periodName,
        ready: current != null,
        expired: false,
        validFrom: current?.validFrom,
        validTo: current?.validTo,
      ),
      activities: List.unmodifiable(activities),
      categoryPoints: Map.unmodifiable(categoryPoints),
      categorySources: const [],
      fetchedAt: DateTime.now(),
      isDemo: isDemo,
    );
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
  void clearCache() => _balances.clear();

  String _branchCode(CustomerContext scope) {
    if (!scope.isBranch) {
      throw const FormatException('Pilih cabang untuk melihat EkaPoint');
    }
    final code = scope.branchCustomerCode?.trim();
    return code != null && code.isNotEmpty ? code : scope.refId.toString();
  }
}
