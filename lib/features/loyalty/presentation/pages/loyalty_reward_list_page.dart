import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_point_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_reward_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

class LoyaltyRewardListPage extends StatefulWidget {
  const LoyaltyRewardListPage({super.key, this.initialAvailablePoint});

  final int? initialAvailablePoint;

  static void openDetail(
    BuildContext context,
    LoyaltyReward reward, {
    int availablePointFallback = 0,
  }) {
    final cubit = context.read<LoyaltyPointCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: LoyaltyRewardDetailPage(
            reward: reward,
            availablePointFallback: availablePointFallback,
          ),
        ),
      ),
    );
  }

  @override
  State<LoyaltyRewardListPage> createState() => _LoyaltyRewardListPageState();
}

class _LoyaltyRewardListPageState extends State<LoyaltyRewardListPage> {
  late Future<_RewardCatalogData> _catalog;

  @override
  void initState() {
    super.initState();
    _catalog = _loadCatalog();
  }

  Future<_RewardCatalogData> _loadCatalog() async {
    final json = await DummyJsonLoader.object('loyalty_rewards.json');
    final rows = (json['data'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .map(_RewardCatalogItem.fromJson)
        .toList(growable: false);
    return _RewardCatalogData(
      demoAvailablePoint: (json['available_point'] as num?)?.toInt() ?? 0,
      items: rows,
    );
  }

  Future<void> _refresh() async {
    final nextCatalog = _loadCatalog();
    setState(() {
      _catalog = nextCatalog;
    });
    try {
      await Future.wait<void>([
        nextCatalog.then<void>((_) {}),
        context.read<LoyaltyPointCubit>().loadBalance(),
      ]);
    } catch (_) {
      // FutureBuilder displays the catalog error.
    }
  }

  @override
  Widget build(BuildContext context) => CustomHeaderScaffold(
    title: 'Reward',
    subtitle: 'Tukarkan EkaPoint dengan hadiah pilihan',
    showBackButton: true,
    headerHeight: 160,
    contentTop: 124,
    backgroundColor: const Color(0xFFF6F7F9),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SizedBox(
          width: double.infinity,
          child: BlocBuilder<LoyaltyPointCubit, LoyaltyPointState>(
            builder: (context, state) => FutureBuilder<_RewardCatalogData>(
              future: _catalog,
              builder: (context, snapshot) {
                if (!snapshot.hasData &&
                    snapshot.connectionState != ConnectionState.done) {
                  return const _RewardCatalogLoading();
                }
                if (snapshot.hasError || snapshot.data == null) {
                  return AppRefresh(
                    onRefresh: _refresh,
                    child: _CatalogError(onRetry: _refresh),
                  );
                }

                final catalog = snapshot.data!;
                final availablePoint =
                    state.balance?.availablePoint ??
                    widget.initialAvailablePoint ??
                    catalog.demoAvailablePoint;
                if (catalog.items.isEmpty) {
                  return AppRefresh(
                    onRefresh: _refresh,
                    child: const _CatalogEmpty(),
                  );
                }

                return AppRefresh(
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 28),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    children: [
                      _AvailablePointCard(point: availablePoint),
                      const SizedBox(height: 14),
                      for (
                        var index = 0;
                        index < catalog.items.length;
                        index++
                      ) ...[
                        _RewardCard(
                          item: catalog.items[index],
                          onTap: () => LoyaltyRewardListPage.openDetail(
                            context,
                            catalog.items[index].reward,
                            availablePointFallback: availablePoint,
                          ),
                        ),
                        if (index != catalog.items.length - 1)
                          const SizedBox(height: 14),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _AvailablePointCard extends StatelessWidget {
  const _AvailablePointCard({required this.point});

  final int point;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: AppCardStyles.major,
    child: Container(
      constraints: const BoxConstraints(minHeight: 94),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF0C9), Color(0xFFFFFAEC)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/icons/icon_medali.png',
            width: 40,
            height: 48,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'POIN TERSEDIA',
                  style: TextStyle(
                    color: AppColors.primaryColor,
                    fontFamily: AppFonts.primaryFont,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .45,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberFormat.decimalPattern('id_ID').format(point),
                  key: const Key('reward-available-point'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontFamily: AppFonts.primaryFont,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({required this.item, required this.onTap});

  final _RewardCatalogItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${item.reward.name}, membutuhkan ${item.reward.pointRequired} poin',
    child: DecoratedBox(
      decoration: AppCardStyles.compact,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 2.0,
                child: _RewardBannerImage(reward: item.reward),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.reward.pointRequired} poin',
                            style: const TextStyle(
                              color: Color(0xFF1E293B),
                              fontFamily: AppFonts.primaryFont,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Periode: ${item.period}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryColor,
                              fontFamily: AppFonts.primaryFont,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primaryColor,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RewardImageFallback extends StatelessWidget {
  const _RewardImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFFFFFBEB),
    child: Center(
      child: Icon(
        Icons.card_giftcard_rounded,
        color: Color(0xFFD97706),
        size: 36,
      ),
    ),
  );
}

class _RewardBannerImage extends StatelessWidget {
  const _RewardBannerImage({required this.reward});

  final LoyaltyReward reward;

  @override
  Widget build(BuildContext context) {
    if (reward.resolvedListAssetPath != null) {
      return Image.asset(
        reward.resolvedListAssetPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _RewardImageFallback(),
      );
    }

    final imageUrl = reward.resolvedListImageUrl == null
        ? ''
        : ApiConfig.getImageUrl(reward.resolvedListImageUrl);
    if (imageUrl.isEmpty) return const _RewardImageFallback();

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Shimmer.fromColors(
        baseColor: const Color(0xFFE2E8F0),
        highlightColor: const Color(0xFFF8FAFC),
        child: const ColoredBox(color: Colors.white),
      ),
      errorWidget: (_, __, ___) => const _RewardImageFallback(),
    );
  }
}

class _CatalogError extends StatelessWidget {
  const _CatalogError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      const SizedBox(height: 48),
      const _CatalogStateIcon(
        icon: Icons.cloud_off_rounded,
        backgroundColor: Color(0xFFFFF1F2),
        iconColor: AppColors.primaryColor,
      ),
      const SizedBox(height: 14),
      const Text(
        'Reward belum dapat dimuat',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF1E293B),
          fontFamily: AppFonts.primaryFont,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Periksa koneksi atau coba muat kembali katalog reward.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF64748B),
          fontFamily: AppFonts.primaryFont,
          fontSize: 11,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 14),
      Center(
        child: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Coba Lagi'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryColor,
            side: const BorderSide(color: AppColors.primaryColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
      ),
    ],
  );
}

class _CatalogEmpty extends StatelessWidget {
  const _CatalogEmpty();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    physics: const AlwaysScrollableScrollPhysics(),
    children: const [
      SizedBox(height: 48),
      _CatalogStateIcon(
        icon: Icons.card_giftcard_outlined,
        backgroundColor: Color(0xFFF1F5F9),
        iconColor: Color(0xFF94A3B8),
      ),
      SizedBox(height: 14),
      Text(
        'Reward belum tersedia',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF1E293B),
          fontFamily: AppFonts.primaryFont,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: 6),
      Text(
        'Pilihan reward baru akan tampil di halaman ini.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF64748B),
          fontFamily: AppFonts.primaryFont,
          fontSize: 11,
          height: 1.4,
        ),
      ),
    ],
  );
}

class _CatalogStateIcon extends StatelessWidget {
  const _CatalogStateIcon({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Icon(icon, color: iconColor, size: 28),
    ),
  );
}

class _RewardCatalogLoading extends StatelessWidget {
  const _RewardCatalogLoading();

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: const Color(0xFFE2E8F0),
    highlightColor: const Color(0xFFF8FAFC),
    child: ListView(
      padding: const EdgeInsets.only(bottom: 28),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        _RewardSkeleton(height: 94, radius: 18),
        SizedBox(height: 14),
        _RewardSkeleton(height: 226, radius: 16),
        SizedBox(height: 14),
        _RewardSkeleton(height: 226, radius: 16),
      ],
    ),
  );
}

class _RewardSkeleton extends StatelessWidget {
  const _RewardSkeleton({required this.height, required this.radius});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFF1F5F9)),
    ),
  );
}

class _RewardCatalogData {
  const _RewardCatalogData({
    required this.demoAvailablePoint,
    required this.items,
  });

  final int demoAvailablePoint;
  final List<_RewardCatalogItem> items;
}

class _RewardCatalogItem {
  const _RewardCatalogItem({required this.reward, required this.period});

  final LoyaltyReward reward;
  final String period;

  factory _RewardCatalogItem.fromJson(Map<String, dynamic> json) =>
      _RewardCatalogItem(
        reward: LoyaltyReward.fromJson(json),
        period: json['period']?.toString() ?? '-',
      );
}
