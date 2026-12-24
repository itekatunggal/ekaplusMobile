import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';

abstract class PromotionRepository {
  Future<List<Promotion>> getPromotions({required CustomerContext scope});
}
