import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/cubit/sales_order_cubit.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_summary_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OrderMenuPage extends StatelessWidget {
  const OrderMenuPage({super.key});

  void _openOrders(BuildContext context, {required int initialSection}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => initialSection == 0
            ? const SalesOrderSummaryPage()
            : BlocProvider(
                create: (_) => SalesOrderCubit(),
                child: SalesOrderPage(initialSection: initialSection),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      body: Column(
        children: [
          _OrderHero(onBack: () => Navigator.of(context).pop()),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 28),
                  children: [
                    _OrderMenuTile(
                      icon: Icons.inventory_2_outlined,
                      title: 'Rincian Pesanan',
                      subtitle: 'Lihat rincian pesanan Anda',
                      onTap: () => _openOrders(context, initialSection: 0),
                    ),
                    const SizedBox(height: 14),
                    _OrderMenuTile(
                      icon: Icons.local_shipping_outlined,
                      title: 'Estimasi Pengiriman',
                      subtitle: 'Fitur segera tersedia',
                      onTap: () => AppSnackbar.show(
                        context,
                        message:
                            'Fitur Estimasi Pengiriman sedang dalam pengembangan dan akan segera tersedia.',
                      ),
                    ),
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

class _OrderHero extends StatelessWidget {
  const _OrderHero({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final maxHeroHeight = screenSize.height * .55 < 320
        ? screenSize.height * .55
        : 320.0;
    final height = (screenSize.width * 1093 / 1640).clamp(0.0, maxHeroHeight);

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bannerPesanan.webp',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    CustomHeaderActionButton(
                      tooltip: 'Kembali',
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Pesanan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: AppFonts.primaryFont,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.3,
                          height: 1.2,
                        ),
                      ),
                    ),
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

class _OrderMenuTile extends StatelessWidget {
  const _OrderMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppCardStyles.compact.copyWith(
        border: Border.all(color: AppColors.primaryColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 20, color: AppColors.primaryColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF1E293B),
                            fontFamily: AppFonts.primaryFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.32,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontFamily: AppFonts.primaryFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: AppColors.primaryColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
