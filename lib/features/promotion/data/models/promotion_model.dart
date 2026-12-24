import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';

class PromotionModel extends Promotion {
  const PromotionModel({
    required super.id,
    required super.title,
    required super.summary,
    required super.content,
    required super.status,
    super.coverImage,
    super.bannerImage,
    super.startAt,
    super.endAt,
    super.branchId,
    super.targetAudience,
    super.isDemo,
    super.code,
    super.promoType,
    super.discountPercentage,
    super.discountAmount,
    super.maxDiscountAmount,
    super.minimumPurchaseAmount,
    super.minimumPurchaseQty,
    super.specialPrice,
    super.bonusItem,
    super.bonusQty,
    super.branchScope,
    super.itemScope,
    super.isCombinable,
    super.usageLimit,
    super.usageLimitPerCustomer,
    super.items,
  });

  factory PromotionModel.fromJson(Map<String, dynamic> json) => PromotionModel(
    id: json['id']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    summary: json['summary']?.toString() ?? '',
    content: json['content']?.toString() ?? '',
    status: json['status']?.toString() ?? '',
    coverImage: _text(json['cover_image']),
    bannerImage: _text(json['banner_image']),
    startAt: DateTime.tryParse(json['start_at']?.toString() ?? ''),
    endAt: DateTime.tryParse(json['end_at']?.toString() ?? ''),
    branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
    targetAudience: _text(json['target_audience']),
    isDemo: json['is_demo'] == true || json['is_demo'] == 1,
  );

  factory PromotionModel.fromApiJson(Map<String, dynamic> json) {
    final name = _text(json['name']) ?? '';
    final banner = _image(json['banner']);
    return PromotionModel(
      id: _text(json['id']) ?? name,
      title: _text(json['promo_name']) ?? name,
      summary: _text(json['description']) ?? '',
      content: _text(json['terms_and_conditions']) ?? '',
      status: 'active',
      coverImage: _image(json['promo_image']) ?? banner,
      bannerImage: banner,
      startAt: DateTime.tryParse(json['start_date']?.toString() ?? ''),
      endAt: DateTime.tryParse(json['end_date']?.toString() ?? ''),
      code: _text(json['name']),
      promoType: _text(json['promo_type']),
      discountPercentage: _number(json['discount_percentage']),
      discountAmount: _number(json['discount_amount']),
      maxDiscountAmount: _number(json['max_discount_amount']),
      minimumPurchaseAmount: _number(json['minimum_purchase_amount']),
      minimumPurchaseQty: _number(json['minimum_purchase_qty']),
      specialPrice: _number(json['special_price']),
      bonusItem: _itemLabel(json['bonus_item']),
      bonusQty: _number(json['bonus_qty']),
      branchScope: _text(json['branch_scope']),
      itemScope: _text(json['item_scope']),
      isCombinable: _boolean(json['is_combinable']),
      usageLimit: int.tryParse(json['usage_limit']?.toString() ?? ''),
      usageLimitPerCustomer:
          int.tryParse(json['usage_limit_per_customer']?.toString() ?? ''),
      items: _items(json['items']),
    );
  }

  static num? _number(Object? value) {
    final number = value is num ? value : num.tryParse(value?.toString() ?? '');
    return number != null && number.isFinite && number >= 0 ? number : null;
  }

  static bool? _boolean(Object? value) {
    if (value == null) return null;
    final normalized = value.toString().trim().toLowerCase();
    if (normalized == '1' || normalized == 'true') return true;
    if (normalized == '0' || normalized == 'false') return false;
    return null;
  }

  // The sample API has an empty items array. Accept common label fields only;
  // do not expose arbitrary nested JSON or internal IDs as item names.
  static String? _itemLabel(Object? value) {
    if (value is String) return _text(value);
    if (value is Map) {
      return _text(value['item_name']) ?? _text(value['item_code']);
    }
    return null;
  }

  static List<String> _items(Object? value) {
    if (value is! List) return const [];
    return List<String>.unmodifiable(
      value.map(_itemLabel).whereType<String>().toSet(),
    );
  }

  static String? _image(Object? value) {
    final path = _text(value);
    if (path == null) return null;
    if (path.startsWith('/files/') || path.startsWith('files/')) {
      return Uri.parse(ApiConfig.baseUrl).resolve(path).toString();
    }
    return path;
  }

  static String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
