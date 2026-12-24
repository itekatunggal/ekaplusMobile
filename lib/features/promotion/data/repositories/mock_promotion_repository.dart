import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/promotion/data/models/promotion_model.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/repositories/promotion_repository.dart';

class MockPromotionRepository implements PromotionRepository {
  MockPromotionRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  Future<List<Promotion>> _loadFixtures() async => (await DummyJsonLoader.rows(
    'promo.json',
  )).map(PromotionModel.fromJson).toList(growable: false);

  @override
  Future<List<Promotion>> getPromotions({
    CustomerContext? scope,
    int? branchId,
    String? query,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final normalized = query?.trim().toLowerCase() ?? '';
    final now = _now();
    return (await _loadFixtures())
        .where((promotion) {
          final branchMatches =
              promotion.branchId == null ||
              promotion.branchId == (scope?.branchId ?? branchId);
          final queryMatches =
              normalized.isEmpty ||
              promotion.title.toLowerCase().contains(normalized) ||
              promotion.summary.toLowerCase().contains(normalized);
          return promotion.isActiveAt(now) && branchMatches && queryMatches;
        })
        .toList(growable: false);
  }

  Future<Promotion?> getPromotionById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    for (final promotion in (await _loadFixtures())) {
      if (promotion.id == id && promotion.isActiveAt(_now())) return promotion;
    }
    return null;
  }
}
