import 'package:equatable/equatable.dart';

class Promotion extends Equatable {
  const Promotion({
    required this.id,
    required this.title,
    required this.summary,
    required this.content,
    required this.status,
    this.coverImage,
    this.bannerImage,
    this.startAt,
    this.endAt,
    this.branchId,
    this.targetAudience,
    this.isDemo = false,
    this.code,
    this.promoType,
    this.discountPercentage,
    this.discountAmount,
    this.maxDiscountAmount,
    this.minimumPurchaseAmount,
    this.minimumPurchaseQty,
    this.specialPrice,
    this.bonusItem,
    this.bonusQty,
    this.branchScope,
    this.itemScope,
    this.isCombinable,
    this.usageLimit,
    this.usageLimitPerCustomer,
    this.items = const [],
  });

  final String id;
  final String title;
  final String summary;
  final String content;
  final String status;
  final String? coverImage;
  final String? bannerImage;
  final DateTime? startAt;
  final DateTime? endAt;
  final int? branchId;
  final String? targetAudience;
  final bool isDemo;
  final String? code;
  final String? promoType;
  final num? discountPercentage;
  final num? discountAmount;
  final num? maxDiscountAmount;
  final num? minimumPurchaseAmount;
  final num? minimumPurchaseQty;
  final num? specialPrice;
  final String? bonusItem;
  final num? bonusQty;
  final String? branchScope;
  final String? itemScope;
  final bool? isCombinable;
  final int? usageLimit;
  final int? usageLimitPerCustomer;
  final List<String> items;

  bool isActiveAt(DateTime now) {
    if (status.toLowerCase() != 'active') return false;
    if (startAt != null && now.isBefore(startAt!)) return false;
    if (endAt != null && now.isAfter(endAt!)) return false;
    return true;
  }

  @override
  List<Object?> get props => [
    id,
    title,
    summary,
    content,
    status,
    coverImage,
    bannerImage,
    startAt,
    endAt,
    branchId,
    targetAudience,
    isDemo,
    code,
    promoType,
    discountPercentage,
    discountAmount,
    maxDiscountAmount,
    minimumPurchaseAmount,
    minimumPurchaseQty,
    specialPrice,
    bonusItem,
    bonusQty,
    branchScope,
    itemScope,
    isCombinable,
    usageLimit,
    usageLimitPerCustomer,
    items,
  ];
}
