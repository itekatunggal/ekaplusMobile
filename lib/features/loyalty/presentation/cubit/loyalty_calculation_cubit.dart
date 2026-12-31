import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:bloc/bloc.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter/foundation.dart';

enum LoyaltyCalculationStatus { initial, loading, success, failure }

class LoyaltyCalculationState {
  const LoyaltyCalculationState({
    this.status = LoyaltyCalculationStatus.initial,
    this.ledger,
    this.availablePoint,
    this.activities = const [],
    this.categoryIcons = const {},
    this.categoryPoints = const {},
    this.categorySources = const [],
    this.isDemo = false,
  });

  final LoyaltyCalculationStatus status;
  final LoyaltyLedger? ledger;
  final int? availablePoint;
  final List<LoyaltyPointActivity> activities;
  final Map<String, String> categoryIcons;
  final Map<String, int> categoryPoints;
  final List<LoyaltyCategorySource> categorySources;
  final bool isDemo;

  LoyaltyCalculationState copyWith({
    LoyaltyCalculationStatus? status,
    LoyaltyLedger? ledger,
    int? availablePoint,
    List<LoyaltyPointActivity>? activities,
    Map<String, String>? categoryIcons,
    Map<String, int>? categoryPoints,
    List<LoyaltyCategorySource>? categorySources,
    bool? isDemo,
  }) => LoyaltyCalculationState(
    status: status ?? this.status,
    ledger: ledger ?? this.ledger,
    availablePoint: availablePoint ?? this.availablePoint,
    activities: activities ?? this.activities,
    categoryIcons: categoryIcons ?? this.categoryIcons,
    categoryPoints: categoryPoints ?? this.categoryPoints,
    categorySources: categorySources ?? this.categorySources,
    isDemo: isDemo ?? this.isDemo,
  );
}

class LoyaltyCalculationCubit extends Cubit<LoyaltyCalculationState> {
  LoyaltyCalculationCubit(
    this._service,
    this.gpid, {
    this.bcid,
    this.useDummyData = kDebugMode,
    this.demoState,
  }) : _repository = null,
       scope = null,
       super(const LoyaltyCalculationState());

  LoyaltyCalculationCubit.scoped(this._repository, this.scope)
    : _service = null,
      gpid = scope?.gpid ?? 0,
      bcid = scope?.branchCustomerCode ?? scope?.bcid?.toString(),
      useDummyData = false,
      demoState = null,
      super(const LoyaltyCalculationState());

  final LoyaltyService? _service;
  final EkapoinRepository? _repository;
  final CustomerContext? scope;
  final int gpid;
  final String? bcid;
  final bool useDummyData;
  final LoyaltyCalculationState? demoState;
  int _calculationRequestVersion = 0;

  Future<void> load() async {
    await loadCalculation();
  }

  Future<void> loadCalculation() async {
    final version = ++_calculationRequestVersion;
    if (demoState != null) {
      emit(demoState!);
      return;
    }
    final hasExistingData = state.status == LoyaltyCalculationStatus.success;
    if (!hasExistingData) {
      emit(state.copyWith(status: LoyaltyCalculationStatus.loading));
    }
    if (_repository != null && scope != null) {
      try {
        final snapshot = await _repository.getSnapshot(
          scope!,
          forceRefresh: hasExistingData,
        );
        if (version != _calculationRequestVersion || isClosed) return;
        emit(
          LoyaltyCalculationState(
            status: LoyaltyCalculationStatus.success,
            ledger: snapshot.ledger,
            availablePoint: snapshot.balance.availablePoint,
            activities: snapshot.activities,
            categoryPoints: snapshot.categoryPoints,
            categorySources: snapshot.categorySources,
            isDemo: snapshot.isDemo,
          ),
        );
      } catch (_) {
        if (version != _calculationRequestVersion || isClosed) return;
        if (!hasExistingData) {
          emit(state.copyWith(status: LoyaltyCalculationStatus.failure));
        }
      }
      return;
    }
    final service = _service;
    if (service == null) {
      emit(state.copyWith(status: LoyaltyCalculationStatus.failure));
      return;
    }
    if (useDummyData) {
      try {
        final dummy = await _dummyState();
        if (version != _calculationRequestVersion || isClosed) return;
        emit(dummy);
      } catch (_) {
        if (version != _calculationRequestVersion || isClosed) return;
        if (!hasExistingData) {
          emit(state.copyWith(status: LoyaltyCalculationStatus.failure));
        }
        return;
      }
      try {
        final categoryIcons = await service.getCategoryIcons();
        if (version != _calculationRequestVersion || isClosed) return;
        emit(state.copyWith(categoryIcons: categoryIcons));
      } catch (_) {
        // Dummy points remain usable when category icons cannot be loaded.
      }
      return;
    }
    try {
      final normalizedBcid = bcid?.trim() ?? '';
      final results = await Future.wait<Object?>([
        service.getActiveLedger(gpid),
        service.getLedgerHistory(gpid),
        if (normalizedBcid.isNotEmpty)
          service
              .getHistory(normalizedBcid, limit: 100)
              .catchError((_) => <LoyaltyRedemption>[])
        else
          Future.value(const <LoyaltyRedemption>[]),
        service.getCategoryIcons().catchError((_) => <String, String>{}),
      ]);
      final ledger = results[0] as LoyaltyLedger?;
      final ledgers = results[1] as List<LoyaltyLedger>;
      final redemptions = results[2] as List<LoyaltyRedemption>;
      final categoryIcons = results[3] as Map<String, String>;
      if (version != _calculationRequestVersion || isClosed) return;

      final detailGroups = await Future.wait(
        ledgers.map(
          (item) => service
              .getCalculationDetails(item.calculationId)
              .catchError((_) => <LoyaltyEarningDetail>[]),
        ),
      );
      if (version != _calculationRequestVersion || isClosed) return;

      final activities =
          <LoyaltyPointActivity>[
            for (var index = 0; index < ledgers.length; index++)
              if (_earnedPoint(detailGroups[index], ledgers[index]) > 0)
                LoyaltyPointActivity(
                  id: 'earned-${ledgers[index].calculationId}',
                  title: 'Poin dari pembelian',
                  description: ledgers[index].periodName,
                  point: _earnedPoint(detailGroups[index], ledgers[index]),
                  type: LoyaltyPointActivityType.earned,
                  occurredAt: ledgers[index].validFrom,
                  categoryPoints: _categoryPoints(detailGroups[index]),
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
          ]..sort((first, second) {
            final firstDate = first.occurredAt;
            final secondDate = second.occurredAt;
            if (firstDate == null && secondDate == null) return 0;
            if (firstDate == null) return 1;
            if (secondDate == null) return -1;
            return secondDate.compareTo(firstDate);
          });

      emit(
        state.copyWith(
          status: LoyaltyCalculationStatus.success,
          ledger: ledger,
          activities: activities,
          categoryIcons: categoryIcons,
        ),
      );
    } catch (_) {
      if (version != _calculationRequestVersion || isClosed) return;
      if (!hasExistingData) {
        emit(state.copyWith(status: LoyaltyCalculationStatus.failure));
      }
    }
  }

  int _earnedPoint(List<LoyaltyEarningDetail> details, LoyaltyLedger ledger) {
    final calculated = details.fold<int>(
      0,
      (total, detail) => total + detail.awardedPoint,
    );
    return calculated > 0 ? calculated : ledger.earnedPoint;
  }

  Map<String, int> _categoryPoints(List<LoyaltyEarningDetail> details) {
    final result = <String, int>{};
    for (final detail in details) {
      if (detail.awardedPoint <= 0) continue;
      final category = detail.category.trim().isEmpty
          ? 'Kategori lainnya'
          : detail.category.trim();
      result.update(
        category,
        (point) => point + detail.awardedPoint,
        ifAbsent: () => detail.awardedPoint,
      );
    }
    return result;
  }

  Future<LoyaltyCalculationState> _dummyState() async {
    final response = await DummyJsonLoader.object('loyalty_calculation.json');
    final data = Map<String, dynamic>.from(response['data'] as Map);
    return LoyaltyCalculationState(
      status: LoyaltyCalculationStatus.success,
      ledger: LoyaltyLedger.fromJson(
        Map<String, dynamic>.from(data['ledger'] as Map),
      ),
      activities: (data['activities'] as List)
          .map((row) {
            final item = Map<String, dynamic>.from(row as Map);
            return LoyaltyPointActivity(
              id: item['id'] as String,
              title: item['title'] as String,
              description: item['description'] as String,
              point: item['point'] as int,
              type: LoyaltyPointActivityType.values.byName(
                item['type'] as String,
              ),
              occurredAt: DateTime.tryParse(
                item['occurred_at']?.toString() ?? '',
              ),
              categoryPoints: Map<String, int>.from(
                item['category_points'] as Map,
              ),
            );
          })
          .toList(growable: false),
    );
  }
}

class LoyaltySourceState {
  const LoyaltySourceState({
    this.status = LoyaltyCalculationStatus.initial,
    this.items = const [],
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.hasMore = true,
  });

  final LoyaltyCalculationStatus status;
  final List<LoyaltyPurchaseSource> items;
  final bool loadingMore;
  final bool loadMoreFailed;
  final bool hasMore;

  LoyaltySourceState copyWith({
    LoyaltyCalculationStatus? status,
    List<LoyaltyPurchaseSource>? items,
    bool? loadingMore,
    bool? loadMoreFailed,
    bool? hasMore,
  }) => LoyaltySourceState(
    status: status ?? this.status,
    items: items ?? this.items,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    hasMore: hasMore ?? this.hasMore,
  );
}

class LoyaltySourceCubit extends Cubit<LoyaltySourceState> {
  LoyaltySourceCubit(
    this._service, {
    required this.calculationId,
    required this.account,
  }) : super(const LoyaltySourceState());

  static const _pageSize = 20;
  final LoyaltyService _service;
  final int calculationId;
  final String account;

  int _revision = 0;
  Future<void> load() async {
    final revision = ++_revision;
    emit(
      state.copyWith(
        status: LoyaltyCalculationStatus.loading,
        loadingMore: false,
      ),
    );
    try {
      final items = await _service.getCalculationSources(
        calculationId: calculationId,
        account: account,
        limit: _pageSize,
      );
      if (!isClosed && revision == _revision) {
        emit(
          LoyaltySourceState(
            status: LoyaltyCalculationStatus.success,
            items: items,
            hasMore: items.length == _pageSize,
          ),
        );
      }
    } catch (_) {
      if (!isClosed && revision == _revision) {
        emit(
          state.copyWith(
            status: LoyaltyCalculationStatus.failure,
            loadingMore: false,
          ),
        );
      }
    }
  }

  Future<void> loadMore() async {
    final revision = _revision;
    if (state.status != LoyaltyCalculationStatus.success ||
        state.loadingMore ||
        !state.hasMore) {
      return;
    }
    emit(state.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final page = (state.items.length ~/ _pageSize) + 1;
      final more = await _service.getCalculationSources(
        calculationId: calculationId,
        account: account,
        page: page,
        limit: _pageSize,
      );
      if (!isClosed && revision == _revision) {
        emit(
          state.copyWith(
            items: [...state.items, ...more],
            loadingMore: false,
            hasMore: more.length == _pageSize,
          ),
        );
      }
    } catch (_) {
      if (!isClosed && revision == _revision) {
        emit(state.copyWith(loadingMore: false, loadMoreFailed: true));
      }
    }
  }
}
