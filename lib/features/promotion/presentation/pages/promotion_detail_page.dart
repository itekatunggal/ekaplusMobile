import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';
import 'package:ekaplus_ekatunggal/features/promotion/presentation/cubit/promotion_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

const _sectionGap = SizedBox(height: 12);
const _maxContentWidth = 680.0;
const _coverAspectRatio = 2.15;

class PromotionDetailResolverPage extends StatelessWidget {
  const PromotionDetailResolverPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => AppRefresh(
    onRefresh: context.read<PromotionCubit>().load,
    child: BlocBuilder<PromotionCubit, PromotionState>(
      builder: (context, state) {
        for (final promo in state.items) {
          if (promo.id == id) return PromotionDetailPage(promotion: promo);
        }
        return _DetailScaffold(
          body: switch (state.status) {
            PromotionStatus.loading => const _DetailLoading(),
            PromotionStatus.error => _DetailMessage(
              icon: Icons.error_outline_rounded,
              title: 'Promo belum dapat dimuat',
              message: 'Coba muat ulang detail promo.',
              onRetry: context.read<PromotionCubit>().load,
            ),
            PromotionStatus.noCompany => const _DetailMessage(
              icon: Icons.storefront_outlined,
              title: 'Pilih perusahaan',
              message: 'Pilih perusahaan di Beranda untuk melihat promo.',
            ),
            PromotionStatus.ready => const _DetailMessage(
              icon: Icons.local_offer_outlined,
              title: 'Promo tidak tersedia',
              message: 'Kembali ke daftar promo untuk melihat promo lain.',
            ),
          },
        );
      },
    ),
  );
}

class PromotionDetailPage extends StatelessWidget {
  const PromotionDetailPage({super.key, required this.promotion});

  final Promotion promotion;

  @override
  Widget build(BuildContext context) {
    final benefit = _Benefit.fromPromotion(promotion);
    final details = <_Info>[
      if (_positive(promotion.minimumPurchaseAmount))
        _Info(
          Icons.shopping_cart_outlined,
          'Minimal pembelian',
          _rupiah(promotion.minimumPurchaseAmount!),
        ),
      if (_positive(promotion.maxDiscountAmount) &&
          (benefit?.kind == _BenefitKind.percentage ||
              benefit?.kind == _BenefitKind.amount))
        _Info(
          Icons.account_balance_wallet_outlined,
          'Maksimal diskon',
          _rupiah(promotion.maxDiscountAmount!),
        ),
      if (_positive(promotion.minimumPurchaseQty))
        _Info(
          Icons.inventory_2_outlined,
          'Minimal kuantitas',
          _number(promotion.minimumPurchaseQty!),
        ),
    ];

    final banner = ApiConfig.getImageUrl(promotion.bannerImage);
    final cover = ApiConfig.getImageUrl(promotion.coverImage);
    final hasImage = banner.isNotEmpty || cover.isNotEmpty;
    final code = promotion.code?.trim() ?? '';
    final simulate = _canSimulate(promotion, benefit);
    final terms = _hasTerms(promotion);
    return _DetailScaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Column(
            children: [
              Expanded(
                child: _DetailScroll(
                  children: [
                    if (hasImage)
                      _PromotionCover(banner: banner, cover: cover)
                    else
                      _Voucher(benefit: benefit),
                    _sectionGap,
                    _Overview(
                      promotion: promotion,
                      benefit: benefit,
                      details: details,
                      showBenefit: hasImage,
                    ),
                    if (simulate || terms)
                      _PromoSections(
                        key: ValueKey(promotion.id),
                        promotion: promotion,
                        simulate: simulate,
                        terms: terms,
                      ),
                  ],
                ),
              ),
              if (code.isNotEmpty &&
                  MediaQuery.viewInsetsOf(context).bottom == 0)
                _PromoCode(code: code),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailScaffold extends StatelessWidget {
  const _DetailScaffold({required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final heading = dark ? colors.onSurface : const Color(0xFF1E293B);
    final secondary = dark ? colors.onSurfaceVariant : const Color(0xFF475569);
    final muted = dark ? colors.onSurfaceVariant : const Color(0xFF56657A);

    TextStyle style(
      double size,
      Color color,
      FontWeight weight,
      double height,
    ) => TextStyle(
      fontFamily: AppFonts.primaryFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

    final text = theme.textTheme.copyWith(
      titleLarge: style(15, heading, FontWeight.w600, 1.25),
      titleMedium: style(13, heading, FontWeight.w600, 1.25),
      titleSmall: style(12, heading, FontWeight.w600, 1.32),
      bodyLarge: style(12, heading, FontWeight.w500, 1.32),
      bodyMedium: style(12, secondary, FontWeight.w400, 1.4),
      bodySmall: style(11, muted, FontWeight.w400, 1.4),
      labelSmall: style(10.5, muted, FontWeight.w600, 1.3),
    );
    final surface = dark ? colors.surface : Colors.white;
    return Scaffold(
      backgroundColor: dark ? colors.surfaceContainerLowest : Colors.white,
      appBar: AppBar(
        title: const Text('Detail Promo'),
        titleTextStyle: text.titleLarge,
        backgroundColor: surface,
        foregroundColor: heading,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: 12),
        child: Theme(
          data: theme.copyWith(textTheme: text),
          child: DefaultTextStyle(style: text.bodySmall!, child: body),
        ),
      ),
    );
  }
}

class _DetailScroll extends StatelessWidget {
  const _DetailScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxContentWidth),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(bottom: 28),
        children: children,
      ),
    ),
  );
}

class _DetailMessage extends StatelessWidget {
  const _DetailMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasError = onRetry != null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasError ? _tint(context) : _surfaceAlt(context),
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: hasError ? _accent(context) : text.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: text.titleMedium),
              const SizedBox(height: 4),
              Text(message, textAlign: TextAlign.center, style: text.bodySmall),
              if (hasError) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _accent(context),
                    side: BorderSide(color: _accent(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                    textStyle: text.bodyLarge,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailLoading extends StatelessWidget {
  const _DetailLoading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat detail promo',
    child: _DetailScroll(
      children: [
        const _CoverFrame(child: _PromoShimmer()),
        _sectionGap,
        _SectionInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SizedBox(width: 80, height: 12, child: _PromoShimmer()),
              SizedBox(height: 12),
              FractionallySizedBox(
                widthFactor: .72,
                child: SizedBox(height: 16, child: _PromoShimmer()),
              ),
              SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 12,
                child: _PromoShimmer(),
              ),
              SizedBox(height: 4),
              FractionallySizedBox(
                widthFactor: .56,
                child: SizedBox(height: 12, child: _PromoShimmer()),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PromoShimmer extends StatelessWidget {
  const _PromoShimmer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const block = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
      child: SizedBox.expand(),
    );
    final base = dark
        ? theme.colorScheme.surfaceContainerHigh
        : Colors.grey.shade300;
    if (MediaQuery.disableAnimationsOf(context)) {
      return ColoredBox(color: base);
    }
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: dark
          ? theme.colorScheme.surfaceContainerHighest
          : Colors.grey.shade100,
      child: block,
    );
  }
}

bool _positive(num? value) => value != null && value.isFinite && value > 0;
bool _all(String? value) => value?.trim().toLowerCase() == 'all';
bool _selected(String? value) => value?.trim().toLowerCase() == 'selected';

String _number(num value) {
  // Indonesian number formatting without adding package dependencies.
  final raw = value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);
  final parts = raw.split('.');
  final grouped = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  if (parts.length == 1) return grouped;
  final decimals = parts.last.replaceFirst(RegExp(r'0+$'), '');
  return decimals.isEmpty ? grouped : '$grouped,$decimals';
}

String _rupiah(num value) => 'Rp${_number(value)}';

String _date(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

String? _period(Promotion promo) {
  final start = promo.startAt;
  final end = promo.endAt;
  if (start != null && end != null) return '${_date(start)} – ${_date(end)}';
  if (start != null) return 'Mulai ${_date(start)}';
  if (end != null) return 'Hingga ${_date(end)}';
  return null;
}

Color _accent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFFECACA)
    : AppColors.primaryColor;

Color _tint(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Color.alphaBlend(
        AppColors.primaryColor.withValues(alpha: .25),
        Theme.of(context).colorScheme.surface,
      )
    : const Color(0xFFFFF1F2);

Color _surfaceAlt(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Theme.of(context).colorScheme.surfaceContainerHigh
    : AppColors.background;

BoxDecoration _bannerDecoration() =>
    const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(10)));

Color _dividerColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Theme.of(context).colorScheme.outlineVariant
    : const Color(0xFFE5E7EB);

enum _BenefitKind { percentage, amount, bonus, price }

class _Benefit {
  const _Benefit(
    this.kind,
    this.type,
    this.label,
    this.value,
    this.icon, {
    this.subtitle,
  });

  final _BenefitKind kind;
  final String type;
  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;

  static _Benefit? fromPromotion(Promotion p) {
    final percentage = _positive(p.discountPercentage);
    final amount = _positive(p.discountAmount);
    final price = _positive(p.specialPrice);
    final bonus = _positive(p.bonusQty) || (p.bonusItem ?? '').isNotEmpty;
    final type = (p.promoType ?? '').trim().toLowerCase();
    if (type == 'percentage discount' ||
        (type.isEmpty && percentage && !amount && !price && !bonus)) {
      return percentage
          ? _Benefit(
              _BenefitKind.percentage,
              'Diskon Persentase',
              'Diskon pembelian',
              '${_number(p.discountPercentage!)}%',
              Icons.percent,
            )
          : null;
    }
    if (type == 'amount discount' ||
        type == 'fixed discount' ||
        type == 'fixed amount discount' ||
        (type.isEmpty && amount && !percentage && !price && !bonus)) {
      return amount
          ? _Benefit(
              _BenefitKind.amount,
              'Potongan Harga',
              'Potongan langsung',
              _rupiah(p.discountAmount!),
              Icons.payments_outlined,
            )
          : null;
    }
    if (type == 'bonus item' ||
        type == 'free item' ||
        (type.isEmpty && bonus && !percentage && !amount && !price)) {
      return bonus
          ? _Benefit(
              _BenefitKind.bonus,
              'Bonus Produk',
              'Bonus pembelian',
              _positive(p.bonusQty)
                  ? '${_number(p.bonusQty!)} unit'
                  : 'Produk bonus',
              Icons.card_giftcard_outlined,
              subtitle: p.bonusItem,
            )
          : null;
    }
    if (type == 'special price' ||
        (type.isEmpty && price && !percentage && !amount && !bonus)) {
      return price
          ? _Benefit(
              _BenefitKind.price,
              'Harga Spesial',
              'Harga khusus',
              _rupiah(p.specialPrice!),
              Icons.sell_outlined,
            )
          : null;
    }
    // Unknown enum: show the API type and terms, not an invented discount.
    return null;
  }
}

class _SectionInset extends StatelessWidget {
  const _SectionInset({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: child,
    );
  }
}

class _CoverFrame extends StatelessWidget {
  const _CoverFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: _bannerDecoration(),
    child: AspectRatio(
      aspectRatio: _coverAspectRatio,
      child: ColoredBox(color: _surfaceAlt(context), child: child),
    ),
  );
}

class _PromotionCover extends StatelessWidget {
  const _PromotionCover({required this.banner, required this.cover});
  final String banner;
  final String cover;

  @override
  Widget build(BuildContext context) {
    const fallback = _TicketArt(icon: Icons.local_offer_rounded);
    Widget image(String url, Widget onError) => CachedNetworkImage(
      imageUrl: url,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.contain,
      placeholder: (_, _) => const _PromoShimmer(),
      errorWidget: (_, _, _) => onError,
    );
    final coverWidget = cover.isEmpty || cover == banner
        ? fallback
        : image(cover, fallback);
    return _CoverFrame(
      child: banner.isEmpty ? coverWidget : image(banner, coverWidget),
    );
  }
}

class _Voucher extends StatelessWidget {
  const _Voucher({required this.benefit});
  final _Benefit? benefit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _bannerDecoration(),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF8EE), Color(0xFFFFDFD1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (benefit?.label ?? 'Ekaplus').toUpperCase(),
                      style: text.labelSmall!.copyWith(
                        color: const Color(0xFF913C2D),
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      benefit?.value ?? 'Promo pilihan',
                      style: text.titleLarge!.copyWith(
                        fontSize: benefit?.kind == _BenefitKind.percentage
                            ? 28
                            : 18,
                        color: const Color(0xFFA41923),
                        height: 1.15,
                        letterSpacing: -.7,
                      ),
                    ),
                    if (benefit?.subtitle case final subtitle?)
                      Text(
                        subtitle,
                        style: text.bodyLarge!.copyWith(
                          color: const Color(0xFF62271C),
                        ),
                      ),
                  ],
                ),
              ),
              if (MediaQuery.textScalerOf(context).scale(14) < 22)
                SizedBox(
                  width: 110,
                  height: 100,
                  child: _TicketArt(
                    icon: benefit?.icon ?? Icons.local_offer_rounded,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketArt extends StatelessWidget {
  const _TicketArt({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: FittedBox(
        child: SizedBox(
          width: 130,
          height: 110,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: .21,
                child: const Icon(
                  Icons.confirmation_number_rounded,
                  size: 106,
                  color: Color(0xFFFFB742),
                ),
              ),
              Transform.rotate(
                angle: -.22,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.confirmation_number_rounded,
                      size: 102,
                      color: AppColors.primaryColor,
                      shadows: [
                        Shadow(
                          color: Color(0x339B1B12),
                          offset: Offset(2, 6),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    ColoredBox(
                      color: AppColors.primaryColor,
                      child: Icon(icon, color: Colors.white, size: 38),
                    ),
                  ],
                ),
              ),
              const Positioned(
                top: 2,
                left: 6,
                child: Icon(
                  Icons.auto_awesome,
                  color: Color(0xFFE89017),
                  size: 22,
                ),
              ),
              const Positioned(
                bottom: 4,
                right: 6,
                child: Icon(
                  Icons.star_rounded,
                  color: Color(0xFFE89017),
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.promotion,
    required this.benefit,
    required this.details,
    required this.showBenefit,
  });
  final Promotion promotion;
  final _Benefit? benefit;
  final List<_Info> details;
  final bool showBenefit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final period = _period(promotion);
    final now = DateTime.now();
    final active = promotion.isActiveAt(now);
    final status = promotion.endAt?.isBefore(now) == true
        ? 'Berakhir'
        : promotion.startAt?.isAfter(now) == true
        ? 'Belum dimulai'
        : active
        ? 'Aktif'
        : 'Tidak aktif';
    final statusColor = !active
        ? text.bodySmall!.color!
        : theme.brightness == Brightness.dark
        ? const Color(0xFFA7F3D0)
        : const Color(0xFF047857);
    final type = benefit?.type ?? promotion.promoType?.trim() ?? '';

    return _SectionInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '●  $status',
                style: text.labelSmall!.copyWith(color: statusColor),
              ),
              if (type.isNotEmpty) Text(type, style: text.labelSmall),
              if (promotion.isDemo) Text('Konten demo', style: text.labelSmall),
            ],
          ),
          const SizedBox(height: 10),
          Text(promotion.title, style: text.titleLarge),
          if (promotion.summary.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(promotion.summary.trim(), style: text.bodyMedium),
          ],
          if (showBenefit && benefit != null) ...[
            const SizedBox(height: 14),
            _BenefitStrip(benefit: benefit!),
          ],
          if (period != null || details.isNotEmpty) ...[
            Divider(height: 26, color: _dividerColor(context)),
            if (period != null)
              _InfoTile(
                info: _Info(
                  Icons.calendar_today_outlined,
                  'Periode promo',
                  period,
                ),
              ),
            for (final detail in details) _InfoTile(info: detail),
          ],
        ],
      ),
    );
  }
}

class _Info {
  const _Info(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

class _BenefitStrip extends StatelessWidget {
  const _BenefitStrip({required this.benefit});
  final _Benefit benefit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final value = Text(
      benefit.value,
      style: text.titleLarge!.copyWith(fontSize: 18, color: _accent(context)),
    );
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(benefit.label, style: text.bodyLarge),
        if (benefit.subtitle case final subtitle?)
          Text(subtitle, style: text.bodyMedium),
      ],
    );
    return ColoredBox(
      color: _tint(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: LayoutBuilder(
          builder: (context, bounds) {
            if (bounds.maxWidth < MediaQuery.textScalerOf(context).scale(245) ||
                benefit.value.length > 8) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [label, const SizedBox(height: 4), value],
              );
            }
            return Row(
              children: [
                Icon(benefit.icon, size: 18, color: _accent(context)),
                const SizedBox(width: 8),
                Expanded(child: label),
                const SizedBox(width: 6),
                Flexible(
                  child: Align(alignment: Alignment.centerRight, child: value),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.info});
  final _Info info;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final label = Text(info.label, style: text.bodySmall);
          final value = Text(info.value, style: text.titleSmall);
          final scale = MediaQuery.textScalerOf(context);
          if (bounds.maxWidth <
              scale.scale(info.value.length > 19 ? 340 : 270)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, const SizedBox(height: 3), value],
            );
          }
          return Row(
            children: [
              Icon(info.icon, size: 15, color: _accent(context)),
              const SizedBox(width: 8),
              Expanded(flex: 4, child: label),
              const SizedBox(width: 6),
              Expanded(
                flex: 6,
                child: Text(
                  info.value,
                  textAlign: TextAlign.end,
                  style: text.titleSmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PromoCode extends StatelessWidget {
  const _PromoCode({required this.code});
  final String code;

  Future<void> _copy(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: code));
    } on PlatformException {
      if (context.mounted) _notify(context, 'Kode promo gagal disalin');
      return;
    }
    if (context.mounted) _notify(context, 'Kode promo disalin');
  }

  void _notify(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: _dividerColor(context))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final reference = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Kode promo', style: text.bodySmall),
              Text(
                code,
                style: text.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          );
          final compact =
              bounds.maxWidth < MediaQuery.textScalerOf(context).scale(290);
          return Row(
            children: [
              Expanded(child: reference),
              const SizedBox(width: 8),
              if (compact)
                IconButton(
                  tooltip: 'Salin kode promo',
                  onPressed: () => _copy(context),
                  icon: Icon(Icons.copy_outlined, color: _accent(context)),
                )
              else
                FilledButton.icon(
                  onPressed: () => _copy(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: text.titleSmall,
                  ),
                  icon: const Icon(Icons.copy_outlined, size: 16),
                  label: const Text('Salin kode'),
                ),
            ],
          );
        },
      ),
    );
  }
}

bool _canSimulate(Promotion p, _Benefit? benefit) =>
    !p.isDemo &&
    p.startAt != null &&
    p.endAt != null &&
    benefit?.kind == _BenefitKind.percentage &&
    p.isActiveAt(DateTime.now()) &&
    _all(p.itemScope) &&
    !_positive(p.minimumPurchaseQty) &&
    _positive(p.discountPercentage) &&
    p.discountPercentage! <= 100;

class _PromoSections extends StatefulWidget {
  const _PromoSections({
    super.key,
    required this.promotion,
    required this.simulate,
    required this.terms,
  });

  final Promotion promotion;
  final bool simulate;
  final bool terms;

  @override
  State<_PromoSections> createState() => _PromoSectionsState();
}

class _PromoSectionsState extends State<_PromoSections>
    with SingleTickerProviderStateMixin {
  bool _showTerms = true;
  late final _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  late final _fade = _transition.drive(CurveTween(curve: Curves.easeOut));
  late final _slide = _fade.drive(
    Tween(begin: const Offset(0, .025), end: Offset.zero),
  );

  @override
  void dispose() {
    _transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.brightness == Brightness.dark
        ? theme.colorScheme.surface
        : Colors.white;
    final hasTabs = widget.simulate && widget.terms;
    final showTerms = widget.terms && (!widget.simulate || _showTerms);
    final border = Border.all(color: _dividerColor(context));
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasTabs) ...[
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: _surfaceAlt(context),
                border: border,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  for (final (label, terms) in [
                    ('Ketentuan Promo', true),
                    ('Simulasi Diskon', false),
                  ])
                    Expanded(
                      child: Semantics(
                        selected: showTerms == terms,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: showTerms == terms
                                ? AppColors.primaryColor
                                : null,
                            foregroundColor: showTerms == terms
                                ? Colors.white
                                : theme.textTheme.bodyMedium?.color,
                            textStyle: theme.textTheme.titleSmall,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 44),
                          ),
                          onPressed: () {
                            if (showTerms == terms) return;
                            FocusScope.of(context).unfocus();
                            setState(() => _showTerms = terms);
                            if (!MediaQuery.disableAnimationsOf(context)) {
                              _transition.forward(from: 0);
                            }
                          },
                          child: Text(label, textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surface,
              border: border,
              borderRadius: BorderRadius.circular(18),
            ),
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      showTerms ? 'Ketentuan Promo' : 'Simulasi Diskon',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    if (widget.simulate)
                      Visibility(
                        visible: !showTerms,
                        maintainState: true,
                        child: _DiscountSimulator(promotion: widget.promotion),
                      ),
                    if (showTerms) _TermsList(promotion: widget.promotion),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscountSimulator extends StatefulWidget {
  const _DiscountSimulator({required this.promotion});
  final Promotion promotion;
  @override
  State<_DiscountSimulator> createState() => _DiscountSimulatorState();
}

class _DiscountSimulatorState extends State<_DiscountSimulator> {
  int? _amount;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _choose(int value) {
    FocusScope.of(context).unfocus();
    final digits = value.toString();
    _controller.value = TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
    setState(() => _amount = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = widget.promotion;
    final amount = _amount;
    final minimum = p.minimumPurchaseAmount ?? 0;
    final cap = p.maxDiscountAmount;
    final presets = <int>[
      if (minimum > 0)
        for (final factor in [1, 2, 3])
          if (minimum.ceil() * factor <= 999999999999) minimum.ceil() * factor,
    ];
    final eligible = amount != null && amount >= minimum && amount > 0;
    final num raw = amount != null && amount > 0 && amount >= minimum
        ? amount * p.discountPercentage! / 100
        : 0;
    final num discount = cap != null && cap > 0 && raw > cap ? cap : raw;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: theme.brightness == Brightness.dark
            ? theme.colorScheme.outlineVariant
            : const Color(0xFFE2E8F0),
      ),
    );
    return _SectionInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masukkan total belanja untuk melihat perkiraan penghematan.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            style: theme.textTheme.bodyLarge,
            cursorColor: _accent(context),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(12),
            ],
            decoration: InputDecoration(
              labelText: 'Nominal pembelian',
              hintText: 'Contoh: 7500000',
              prefixText: 'Rp ',
              labelStyle: theme.textTheme.bodyLarge,
              hintStyle: theme.textTheme.bodySmall,
              prefixStyle: theme.textTheme.bodyLarge,
              filled: true,
              fillColor: _surfaceAlt(context),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: inputBorder.copyWith(
                borderSide: BorderSide(color: _accent(context)),
              ),
            ),
            onChanged: (value) => setState(() => _amount = int.tryParse(value)),
          ),
          if (presets.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [
                for (final value in presets)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: amount == value
                          ? _accent(context)
                          : theme.textTheme.bodyMedium!.color,
                      textStyle: theme.textTheme.titleSmall,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: () => _choose(value),
                    child: Text(
                      value % 1000000 == 0
                          ? 'Rp${value ~/ 1000000} jt'
                          : _rupiah(value),
                    ),
                  ),
              ],
            ),
          if (amount != null) ...[
            const SizedBox(height: 12),
            Text(
              'Total belanja: ${_rupiah(amount)}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Estimasi diskon: ${_rupiah(discount)}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Setelah diskon: ${_rupiah(amount - discount)}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: _accent(context),
                fontSize: 14,
              ),
            ),
            if (!eligible && amount < minimum) ...[
              const SizedBox(height: 6),
              Text(
                'Kurang ${_rupiah(minimum - amount)} dari minimal pembelian.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (eligible && _positive(cap) && raw >= cap!) ...[
              const SizedBox(height: 6),
              Text(
                'Batas maksimal diskon tercapai.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
          const SizedBox(height: 10),
          Text(
            'Kelayakan, kuota, dan diskon akhir ditentukan saat transaksi.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

List<_Info> _terms(Promotion p) => [
  if (_all(p.branchScope))
    const _Info(Icons.storefront_outlined, '', 'Berlaku di semua cabang')
  else if (_selected(p.branchScope))
    const _Info(Icons.storefront_outlined, '', 'Berlaku di cabang tertentu'),
  if (_all(p.itemScope))
    const _Info(Icons.inventory_2_outlined, '', 'Berlaku untuk semua produk')
  else if (_selected(p.itemScope))
    const _Info(
      Icons.inventory_2_outlined,
      '',
      'Berlaku untuk produk tertentu',
    ),
  if (_positive(p.usageLimitPerCustomer))
    _Info(
      Icons.repeat,
      '',
      'Maks. ${p.usageLimitPerCustomer} kali per pelanggan',
    ),
  if (_positive(p.usageLimit))
    _Info(
      Icons.groups_outlined,
      '',
      'Batas penggunaan total: ${p.usageLimit} kali',
    ),
  if (p.isCombinable != null)
    _Info(
      Icons.layers_outlined,
      '',
      p.isCombinable!
          ? 'Dapat digabung dengan promo lain'
          : 'Tidak dapat digabung dengan promo lain',
    ),
];

bool _hasTerms(Promotion p) =>
    _terms(p).isNotEmpty ||
    p.content.trim().isNotEmpty ||
    (_selected(p.itemScope) && p.items.isNotEmpty);

class _TermsList extends StatelessWidget {
  const _TermsList({required this.promotion});
  final Promotion promotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final terms = _terms(promotion);
    final items = _selected(promotion.itemScope) ? promotion.items : <String>[];
    final content = promotion.content.trim();
    return _SectionInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final term in terms)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•', style: theme.textTheme.bodyMedium),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(term.value, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
          if (items.isNotEmpty) ...[
            Divider(height: 28, thickness: 1, color: _dividerColor(context)),
            Text('Produk promo', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $item', style: theme.textTheme.bodyMedium),
              ),
          ],
          if (content.isNotEmpty) ...[
            if (terms.isNotEmpty || items.isNotEmpty)
              const SizedBox(height: 14)
            else
              const SizedBox(height: 12),

            Text(content, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
