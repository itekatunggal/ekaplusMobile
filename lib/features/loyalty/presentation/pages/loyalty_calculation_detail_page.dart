import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/category/presentation/widgets/category_icon_image.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_calculation_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/widgets/loyalty_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

// Temporary product toggle. Set to true when the point-source category section
// is ready to be shown again.
const bool _showPointSourceCategories = false;

class LoyaltyCalculationDetailPage extends StatefulWidget {
  const LoyaltyCalculationDetailPage({
    super.key,
    this.groupParentCode,
    this.groupParentName,
    this.onChangeScope,
    this.activeContextName,
  });

  final String? groupParentCode;
  final String? groupParentName;
  final VoidCallback? onChangeScope;
  final String? activeContextName;

  @override
  State<LoyaltyCalculationDetailPage> createState() =>
      _LoyaltyCalculationDetailPageState();
}

class _LoyaltyCalculationDetailPageState
    extends State<LoyaltyCalculationDetailPage> {
  LoyaltyPointActivityType? _filter;

  @override
  Widget build(BuildContext context) {
    return CustomHeaderScaffold(
      title: 'Rincian Poin',
      showBackButton: true,
      onBackPressed: () => Navigator.of(context).pop(),
      backgroundColor: const Color(0xFFF6F7F9),
      headerHeight: 160,
      contentTop: 124,
      bodyPadding: const EdgeInsets.symmetric(horizontal: 12),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: BlocBuilder<LoyaltyCalculationCubit, LoyaltyCalculationState>(
            builder: (context, state) {
              final filteredActivities = _filter == null
                  ? state.activities
                  : state.activities
                        .where((activity) => activity.type == _filter)
                        .toList(growable: false);

              return AppRefresh(
                onRefresh: context.read<LoyaltyCalculationCubit>().load,
                child: ListView(
                  padding: EdgeInsets.zero,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  children: [
                    if (state.status == LoyaltyCalculationStatus.initial ||
                        state.status == LoyaltyCalculationStatus.loading)
                      const _PageSkeleton()
                    else if (state.status == LoyaltyCalculationStatus.failure)
                      _ErrorCard(
                        onRetry: context
                            .read<LoyaltyCalculationCubit>()
                            .loadCalculation,
                      )
                    else ...[
                      _PointSummary(
                        ledger: state.ledger,
                        availablePoint: state.availablePoint,
                        groupParentCode: widget.groupParentCode,
                        groupParentName: widget.groupParentName,
                        onChangeScope: widget.onChangeScope,
                        activeContextName: widget.activeContextName,
                      ),
                      const SizedBox(height: 18),
                      const _SectionHeading(),
                      const SizedBox(height: 8),
                      _PointActivityFilters(
                        selected: _filter,
                        onSelected: (filter) =>
                            setState(() => _filter = filter),
                      ),
                      const SizedBox(height: 10),
                      if (state.activities.isEmpty)
                        const _EmptyTimeline()
                      else if (filteredActivities.isEmpty)
                        const _EmptyTimeline(
                          message: 'Tidak ada aktivitas untuk filter ini.',
                        )
                      else
                        _MonthlyTimeline(activities: filteredActivities),
                    ],
                    const SizedBox(height: 28),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PointActivityFilters extends StatelessWidget {
  const _PointActivityFilters({
    required this.selected,
    required this.onSelected,
  });

  final LoyaltyPointActivityType? selected;
  final ValueChanged<LoyaltyPointActivityType?> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        _chip('Semua', null),
        const SizedBox(width: 6),
        _chip('Diperoleh', LoyaltyPointActivityType.earned),
        const SizedBox(width: 6),
        _chip('Digunakan', LoyaltyPointActivityType.used),
      ],
    ),
  );

  Widget _chip(String label, LoyaltyPointActivityType? value) {
    final isSelected = selected == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      selectedColor: const Color(0xFFFEF2F2),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0),
      ),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primaryColor : const Color(0xFF64748B),
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      visualDensity: VisualDensity.compact,
      showCheckmark: false,
    );
  }
}

class _PointSummary extends StatelessWidget {
  const _PointSummary({
    required this.ledger,
    required this.availablePoint,
    this.groupParentCode,
    this.groupParentName,
    this.onChangeScope,
    this.activeContextName,
  });

  final LoyaltyLedger? ledger;
  final int? availablePoint;
  final String? groupParentCode;
  final String? groupParentName;
  final VoidCallback? onChangeScope;
  final String? activeContextName;

  @override
  Widget build(BuildContext context) {
    final customerName = (groupParentName ?? 'Customer aktif').trim();
    final points = availablePoint ?? ledger?.earnedPoint ?? 0;
    final branchCustomerCode =
        context.read<LoyaltyCalculationCubit>().bcid ?? groupParentCode;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF0C9), Color(0xFFFFFBF1)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE2A3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F172A),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CUSTOMER AKTIF',
                      style: TextStyle(
                        color: Color(0xFF9A7B72),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      customerName.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF7F1D2D),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (onChangeScope != null)
                TextButton(
                  onPressed: onChangeScope,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'Ganti',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          if (activeContextName != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Customer aktif tetap $activeContextName.',
                style: const TextStyle(fontSize: 9, color: Color(0xFF9A7B72)),
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0x33AE152D)),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EKAPOINT',
                      style: TextStyle(
                        color: Color(0xFFAE152D),
                        fontSize: 22,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatPointNumber(points),
                        maxLines: 1,
                        style: const TextStyle(
                          color: Color(0xFFAE152D),
                          fontSize: 44,
                          height: .95,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Poin Tersedia',
                      style: TextStyle(
                        color: Color(0xFF9E9E9E),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 124,
                child: Column(
                  children: [
                    Image.asset(
                      'assets/icons/icon_medali.png',
                      width: 58,
                      height: 58,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: FilledButton(
                        key: const Key('redeem-points-button'),
                        onPressed: () => context.pushNamed(
                          'loyalty-rewards',
                          extra: {
                            if (branchCustomerCode != null &&
                                branchCustomerCode.trim().isNotEmpty)
                              'bcid': branchCustomerCode,
                            'availablePoint': points,
                          },
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFAE152D),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Tukar Poin'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 2),
    child: Text(
      'RIWAYAT POIN',
      style: TextStyle(
        color: Color(0xFF64748B),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: .45,
      ),
    ),
  );
}

class _MonthlyTimeline extends StatelessWidget {
  const _MonthlyTimeline({required this.activities});

  final List<LoyaltyPointActivity> activities;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoyaltyCalculationCubit>();
    final groups = <String, List<LoyaltyPointActivity>>{};
    for (final activity in activities) {
      groups.putIfAbsent(_monthLabel(activity), () => []).add(activity);
    }

    return Column(
      children: groups.entries
          .map((group) {
            final previewActivities = group.value
                .take(3)
                .toList(growable: false);
            final earnedThisMonth = group.value
                .where(
                  (activity) =>
                      activity.type == LoyaltyPointActivityType.earned,
                )
                .fold<int>(0, (total, activity) => total + activity.point);
            final usedThisMonth = group.value
                .where(
                  (activity) => activity.type == LoyaltyPointActivityType.used,
                )
                .fold<int>(0, (total, activity) => total + activity.point);
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 7),
                    child: Text(
                      group.key,
                      style: const TextStyle(
                        color: Color(0xFF334155),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    decoration: AppCardStyles.major,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ...List.generate(previewActivities.length, (index) {
                          return _TimelineItem(
                            activity: previewActivities[index],
                            isFirst: index == 0,
                            isLast: index == previewActivities.length - 1,
                          );
                        }),
                        _MonthlyDetailButton(
                          remainingCount:
                              group.value.length - previewActivities.length,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BlocBuilder<
                                    LoyaltyCalculationCubit,
                                    LoyaltyCalculationState
                                  >(
                                    bloc: cubit,
                                    builder: (_, state) => AppRefresh(
                                      onRefresh: cubit.load,
                                      child: _MonthlyActivityDetailPage(
                                        month: group.key,
                                        activities: state.activities
                                            .where(
                                              (activity) =>
                                                  _monthLabel(activity) ==
                                                  group.key,
                                            )
                                            .toList(growable: false),
                                        categoryIcons: state.categoryIcons,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        _MonthlySummary(
                          earned: earnedThisMonth,
                          used: usedThisMonth,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          })
          .toList(growable: false),
    );
  }

  String _capitalize(String value) => value.isEmpty
      ? value
      : '${value.substring(0, 1).toUpperCase()}${value.substring(1)}';

  String _monthLabel(LoyaltyPointActivity activity) {
    final date = activity.occurredAt;
    return date == null
        ? activity.description
        : _capitalize(DateFormat('MMMM y', 'id_ID').format(date.toLocal()));
  }
}

class _MonthlyDetailButton extends StatelessWidget {
  const _MonthlyDetailButton({
    required this.remainingCount,
    required this.onPressed,
  });

  final int remainingCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
    ),
    child: TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.list_alt_rounded, size: 15),
      label: Text(
        remainingCount > 0
            ? 'Lihat Rincian Bulan ($remainingCount aktivitas lainnya)'
            : 'Lihat Rincian Bulan',
      ),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryColor,
        padding: const EdgeInsets.symmetric(vertical: 10),
        textStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700),
        shape: const RoundedRectangleBorder(),
      ),
    ),
  );
}

class _MonthlyActivityDetailPage extends StatefulWidget {
  const _MonthlyActivityDetailPage({
    required this.month,
    required this.activities,
    required this.categoryIcons,
  });

  final String month;
  final List<LoyaltyPointActivity> activities;
  final Map<String, String> categoryIcons;

  @override
  State<_MonthlyActivityDetailPage> createState() =>
      _MonthlyActivityDetailPageState();
}

class _MonthlyActivityDetailPageState
    extends State<_MonthlyActivityDetailPage> {
  LoyaltyPointActivityType? _filter;

  @override
  Widget build(BuildContext context) {
    final totalEarned = widget.activities
        .where((activity) => activity.type == LoyaltyPointActivityType.earned)
        .fold<int>(0, (total, activity) => total + activity.point);
    final totalUsed = widget.activities
        .where((activity) => activity.type == LoyaltyPointActivityType.used)
        .fold<int>(0, (total, activity) => total + activity.point);
    final monthlyPoint = totalEarned - totalUsed;
    final categoryPoints = _showPointSourceCategories
        ? _monthlyCategoryPoints(widget.activities, widget.categoryIcons)
        : const <_CategoryPointItem>[];
    final filteredActivities = _filter == null
        ? widget.activities
        : widget.activities
              .where((activity) => activity.type == _filter)
              .toList(growable: false);
    final earned = filteredActivities
        .where((activity) => activity.type == LoyaltyPointActivityType.earned)
        .fold<int>(0, (total, activity) => total + activity.point);
    final used = filteredActivities
        .where((activity) => activity.type == LoyaltyPointActivityType.used)
        .fold<int>(0, (total, activity) => total + activity.point);

    return CustomHeaderScaffold(
      title: 'Rincian ${widget.month}',
      showBackButton: true,
      backgroundColor: const Color(0xFFF6F7F9),
      headerHeight: 160,
      contentTop: 124,
      bodyPadding: const EdgeInsets.symmetric(horizontal: 12),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            children: [
              _MonthlyPointSummary(
                month: widget.month,
                point: monthlyPoint,
                earned: totalEarned,
                used: totalUsed,
              ),
              const SizedBox(height: 16),
              if (_showPointSourceCategories) ...[
                _CategoryPointSection(items: categoryPoints),
                const SizedBox(height: 18),
              ],
              const _DetailSectionHeading(title: 'AKTIVITAS POIN'),
              const SizedBox(height: 8),
              _PointActivityFilters(
                selected: _filter,
                onSelected: (filter) => setState(() => _filter = filter),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 8),
                child: Text(
                  '${filteredActivities.length} TRANSAKSI',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .45,
                  ),
                ),
              ),
              if (filteredActivities.isEmpty)
                const _EmptyTimeline(
                  message: 'Tidak ada aktivitas untuk filter ini.',
                )
              else
                Container(
                  decoration: AppCardStyles.major,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ...List.generate(filteredActivities.length, (index) {
                        return _TimelineItem(
                          activity: filteredActivities[index],
                          isFirst: index == 0,
                          isLast: index == filteredActivities.length - 1,
                        );
                      }),
                      _MonthlySummary(earned: earned, used: used),
                    ],
                  ),
                ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  List<_CategoryPointItem> _monthlyCategoryPoints(
    List<LoyaltyPointActivity> activities,
    Map<String, String> categoryIcons,
  ) {
    final normalizedIcons = {
      for (final entry in categoryIcons.entries)
        entry.key.trim().toLowerCase(): entry.value,
    };
    final totals = <String, int>{};
    for (final activity in activities.where(
      (item) => item.type == LoyaltyPointActivityType.earned,
    )) {
      if (activity.categoryPoints.isEmpty) {
        totals.update(
          'Kategori lainnya',
          (point) => point + activity.point,
          ifAbsent: () => activity.point,
        );
        continue;
      }
      for (final entry in activity.categoryPoints.entries) {
        totals.update(
          entry.key,
          (point) => point + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }

    final items =
        totals.entries
            .map(
              (entry) => _CategoryPointItem(
                entry.key,
                entry.value,
                normalizedIcons[entry.key.trim().toLowerCase()],
              ),
            )
            .toList(growable: false)
          ..sort((first, second) => second.point.compareTo(first.point));
    return items;
  }
}

class _CategoryPointItem {
  const _CategoryPointItem(this.name, this.point, this.icon);

  final String name;
  final int point;
  final String? icon;
}

class _DetailSectionHeading extends StatelessWidget {
  const _DetailSectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Text(
      title,
      style: const TextStyle(
        color: Color(0xFF64748B),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: .45,
      ),
    ),
  );
}

class _CategoryPointSection extends StatelessWidget {
  const _CategoryPointSection({required this.items});

  final List<_CategoryPointItem> items;

  @override
  Widget build(BuildContext context) {
    final totalPoint = items.fold<int>(0, (total, item) => total + item.point);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'SUMBER POIN YANG DIPEROLEH',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .45,
                  ),
                ),
              ),
              if (items.isNotEmpty)
                Text(
                  'Total +${formatPointNumber(totalPoint)}',
                  style: const TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Rincian kategori hanya menampilkan poin dari pembelian.',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 8.5),
          ),
        ),
        const SizedBox(height: 9),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            decoration: AppCardStyles.compact,
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Center(
                child: Text(
                  'Belum ada perolehan poin pada bulan ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const SizedBox(height: 8),
                _CategoryPointTile(item: items[index]),
              ],
            ],
          ),
      ],
    );
  }
}

class _CategoryPointTile extends StatelessWidget {
  const _CategoryPointTile({required this.item});

  final _CategoryPointItem item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 9, 13, 9),
    decoration: AppCardStyles.compact,
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 52,
            height: 52,
            child: CategoryIconImage(
              icon: item.icon,
              size: 52,
              fallbackIcon: Icons.category_outlined,
              fallbackColor: const Color(0xFF94A3B8),
              fallbackSize: 25,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Kontribusi ke poin yang diperoleh',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '+${formatPointNumber(item.point)}',
              style: const TextStyle(
                color: Color(0xFF059669),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Poin',
              style: TextStyle(
                color: Color(0xFF059669),
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _MonthlyPointSummary extends StatelessWidget {
  const _MonthlyPointSummary({
    required this.month,
    required this.point,
    required this.earned,
    required this.used,
  });

  final String month;
  final int point;
  final int earned;
  final int used;

  @override
  Widget build(BuildContext context) {
    final pointColor = point >= 0
        ? const Color(0xFF059669)
        : AppColors.primaryColor;
    final iconBackground = point >= 0
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFFF1F2);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppCardStyles.major,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: pointColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PERUBAHAN SALDO',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      month,
                      style: const TextStyle(
                        color: Color(0xFF1E293B),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${point > 0 ? '+' : ''}${formatPointNumber(point)}',
                style: TextStyle(
                  color: pointColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                'Poin',
                style: TextStyle(
                  color: pointColor,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),
          Row(
            children: [
              Expanded(
                child: _PointFlowStat(
                  label: 'Diperoleh',
                  value: earned,
                  icon: Icons.south_west_rounded,
                  color: const Color(0xFF059669),
                  background: const Color(0xFFECFDF5),
                  prefix: '+',
                ),
              ),
              Container(width: 1, height: 32, color: const Color(0xFFF1F5F9)),
              Expanded(
                child: _PointFlowStat(
                  label: 'Digunakan',
                  value: used,
                  icon: Icons.north_east_rounded,
                  color: AppColors.primaryColor,
                  background: const Color(0xFFFFF1F2),
                  prefix: '-',
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              '${formatPointNumber(earned)} diperoleh − ${formatPointNumber(used)} digunakan = ${point > 0 ? '+' : ''}${formatPointNumber(point)} perubahan saldo',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 8.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PointFlowStat extends StatelessWidget {
  const _PointFlowStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
    required this.prefix,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;
  final String prefix;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 14),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 8),
            ),
            const SizedBox(height: 2),
            Text(
              '$prefix${formatPointNumber(value)} Poin',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _MonthlySummary extends StatelessWidget {
  const _MonthlySummary({required this.earned, required this.used});

  final int earned;
  final int used;

  @override
  Widget build(BuildContext context) {
    final net = earned - used;
    final netColor = net >= 0
        ? const Color(0xFF047857)
        : AppColors.primaryColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Total',
            style: TextStyle(
              color: Color(0xFF475569),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${net > 0 ? '+' : ''}${formatPointNumber(net)} Poin',
            style: TextStyle(
              color: netColor,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.activity,
    required this.isFirst,
    required this.isLast,
  });

  final LoyaltyPointActivity activity;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final incoming = activity.type == LoyaltyPointActivityType.earned;
    final color = incoming ? const Color(0xFF059669) : AppColors.primaryColor;
    final background = incoming
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFFF1F2);
    final date = activity.occurredAt;
    final customerNames = activity.categorySources
        .map((source) => source.companyName?.trim())
        .whereType<String>()
        .where((name) => name.isNotEmpty)
        .toSet();
    final activityDescription = activity.description.trim();
    final sourceCustomer = !incoming
        ? null
        : activity.branchCustomerCode != null && activityDescription.isNotEmpty
        ? activityDescription
        : customerNames.isNotEmpty
        ? customerNames.join(', ')
        : null;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!isFirst)
                  const Positioned(
                    top: 0,
                    bottom: 36,
                    child: VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                if (!isLast)
                  const Positioned(
                    top: 36,
                    bottom: 0,
                    child: VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: background,
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withValues(alpha: .22)),
                  ),
                  child: Icon(
                    incoming
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    color: color,
                    size: 15,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.fromLTRB(0, 12, 14, 12),
              decoration: BoxDecoration(
                border: isLast
                    ? null
                    : const Border(
                        bottom: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF1E293B),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (sourceCustomer != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Dari $sourceCustomer',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          date == null
                              ? activity.description
                              : DateFormat(
                                  'd MMMM y',
                                  'id_ID',
                                ).format(date.toLocal()),
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 8.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${incoming ? '+' : '-'}${formatPointNumber(activity.point)}',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Poin',
                    style: TextStyle(
                      color: color.withValues(alpha: .8),
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  const _EmptyTimeline({
    this.message = 'Riwayat aktivitas poin akan tampil di sini.',
  });

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    decoration: AppCardStyles.major,
    child: Column(
      children: [
        const Icon(Icons.timeline_rounded, color: Color(0xFF94A3B8), size: 38),
        const SizedBox(height: 10),
        const Text(
          'Belum Ada Riwayat Poin',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
        ),
      ],
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
    decoration: AppCardStyles.major,
    child: Column(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          color: AppColors.primaryColor,
          size: 36,
        ),
        const SizedBox(height: 10),
        const Text(
          'Riwayat poin belum dapat dimuat',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Coba Lagi'),
        ),
      ],
    ),
  );
}

class _PageSkeleton extends StatelessWidget {
  const _PageSkeleton();

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: const Color(0xFFE2E8F0),
    highlightColor: const Color(0xFFF8FAFC),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 132,
          decoration: AppCardStyles.major.copyWith(color: Colors.white),
        ),
        const SizedBox(height: 18),
        Container(width: 120, height: 10, color: Colors.white),
        const SizedBox(height: 8),
        for (var index = 0; index < 3; index++) ...[
          Container(
            height: 72,
            decoration: AppCardStyles.major.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
        ],
      ],
    ),
  );
}
