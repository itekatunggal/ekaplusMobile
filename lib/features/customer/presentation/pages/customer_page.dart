import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/config/feature_flags.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/pages/billing_page.dart';
import 'package:ekaplus_ekatunggal/features/customer/presentation/widgets/customer_company_card.dart';
import 'package:ekaplus_ekatunggal/features/customer/presentation/widgets/customer_menu_section.dart';
import 'package:ekaplus_ekatunggal/features/customer/presentation/pages/customer_credit_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/customer_point_summary_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/widgets/customer_loyalty_point_card.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/widgets/loyalty_scope_picker_sheet.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/widgets/company_picker_sheet.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/order_menu_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ekaplus_ekatunggal/injection.dart';

class CustomerPage extends StatefulWidget {
  const CustomerPage({super.key});

  @override
  State<CustomerPage> createState() => _CustomerPageState();
}

class _CustomerPageState extends State<CustomerPage> {
  int _creditReloadKey = 0;
  late final CustomerPointSummaryCubit _pointSummaryCubit;
  String? _loyaltyScope;
  ActiveCompanyReady? _lastReadyState;

  @override
  void initState() {
    super.initState();
    _pointSummaryCubit = CustomerPointSummaryCubit(
      myinjection<EkapoinRepository>(),
    );
  }

  @override
  void dispose() {
    _pointSummaryCubit.close();
    super.dispose();
  }

  void _syncPointSummary(CustomerContext? scope) {
    if (scope?.identity == _loyaltyScope) return;
    _loyaltyScope = scope?.identity;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _pointSummaryCubit.loadScope(scope);
    });
  }

  void _showComingSoon(BuildContext context, String feature) {
    AppSnackbar.show(
      context,
      message: '$feature akan segera tersedia',
      type: AppSnackbarType.info,
    );
  }

  void _openOrders(BuildContext context) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => const OrderMenuPage()));
  }

  void _openInvoices(BuildContext context) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => const BillingPage()));
  }

  Future<void> _refresh(BuildContext context) async {
    final companyCubit = context.read<ActiveCompanyCubit>();
    await companyCubit.refreshCompanies();
    if (!mounted) return;
    final state = companyCubit.state;
    if (state is ActiveCompanyReady) _lastReadyState = state;
    final scope = state is ActiveCompanyReady
        ? state.activeContext
        : _lastReadyState?.activeContext;
    await _pointSummaryCubit.loadScope(scope, forceRefresh: true);
    if (!mounted) return;
    setState(() => _creditReloadKey++);
  }

  @override
  Widget build(BuildContext context) => _buildCustomer(context);

  Widget _buildCustomer(BuildContext context) {
    return BlocConsumer<ActiveCompanyCubit, ActiveCompanyState>(
      listener: (context, state) {
        if (state is ActiveCompanyError) {
          AppSnackbar.show(
            context,
            message: 'Data perusahaan belum dapat diperbarui',
            type: AppSnackbarType.error,
          );
        }
      },
      builder: (context, state) {
        if (state is ActiveCompanyReady) _lastReadyState = state;
        final readyState = state is ActiveCompanyReady
            ? state
            : _lastReadyState;

        final activeCompany = readyState?.activeCompany;
        final activeContext = readyState?.activeContext;
        _syncPointSummary(activeContext);

        return BlocProvider<CustomerPointSummaryCubit>.value(
          value: _pointSummaryCubit,
          child: CustomHeaderScaffold(
            title: 'Customer',
            showBackButton: false,
            backgroundColor: const Color(0xFFF6F7F9),

            actions: [
              CustomHeaderActionButton(
                tooltip: 'Bantuan',
                onPressed: () => _showComingSoon(context, 'Panduan customer'),
                icon: const Icon(
                  Icons.help_outline_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),

              CustomHeaderActionButton(
                tooltip: 'Notifikasi',
                onPressed: () => _showComingSoon(context, 'Notifikasi'),
                icon: const Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                    Positioned(
                      right: -1,
                      top: -1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.secondaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(width: 7, height: 7),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: AppRefresh(
                  onRefresh: () => _refresh(context),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    children: [
                      activeContext != null
                          ? CustomerCompanyCard(
                              contextItem: activeContext,
                              onChangeCompany: () =>
                                  showCompanyPickerDialog(context),
                            )
                          : state is ActiveCompanyError
                          ? _CompanyErrorCard(
                              onRetry: () => context
                                  .read<ActiveCompanyCubit>()
                                  .loadCompaniesAndResolveActive(force: true),
                            )
                          : _NoCompanyCard(
                              isLoading:
                                  state is ActiveCompanyInitial ||
                                  state is ActiveCompanyLoading,
                              onAddCompany: () =>
                                  context.pushNamed('companySelection'),
                            ),

                      const SizedBox(height: 14),

                      if (activeContext != null) ...[
                        CustomerLoyaltyPointCard(
                          scopeIdentity: activeContext.identity,
                          onChooseBranch: activeContext.isBranch
                              ? null
                              : () => showCompanyPickerDialog(
                                  context,
                                  branchesOnly: true,
                                ),
                          onCatalogTap:
                              readyState?.isDemo != true &&
                                  activeContext.isBranch
                              ? () async {
                                  await context.pushNamed(
                                    'loyalty-rewards',
                                    extra: {
                                      'bcid':
                                          activeContext.branchCustomerCode ??
                                          activeContext.bcid?.toString(),
                                      if (_pointSummaryCubit
                                                  .state
                                                  .scopeIdentity ==
                                              activeContext.identity &&
                                          _pointSummaryCubit.state.status ==
                                              CustomerPointSummaryStatus
                                                  .success)
                                        'availablePoint': _pointSummaryCubit
                                            .state
                                            .availablePoint,
                                    },
                                  );
                                  if (mounted &&
                                      _loyaltyScope == activeContext.identity) {
                                    await _pointSummaryCubit.loadScope(
                                      activeContext,
                                      forceRefresh: true,
                                    );
                                  }
                                }
                              : null,
                          onDetailTap: () async {
                            final selected = await showLoyaltyScopePicker(
                              context,
                              contexts: readyState!.availableContexts,
                              repository: myinjection<EkapoinRepository>(),
                            );
                            if (!context.mounted || selected == null) return;
                            context.pushNamed(
                              'loyalty-calculation-detail',
                              extra: {
                                'scope': selected,
                                'groupParentName': selected.displayName,
                              },
                            );
                          },
                          onRetry: () => _pointSummaryCubit.loadScope(
                            activeContext,
                            forceRefresh: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      if (activeCompany != null) ...[
                        CustomerCreditSummaryCard(
                          company: activeCompany,
                          reloadKey: _creditReloadKey,
                          onTap: (policy) =>
                              Navigator.of(context, rootNavigator: true).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CustomerCreditDetailPage(
                                    company: activeCompany,
                                    policy: policy,
                                  ),
                                ),
                              ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      CustomerMenuSection(
                        title: 'Entitas & Cabang Perusahaan',
                        items: [
                          CustomerMenuItem(
                            icon: Icons.apartment_rounded,
                            iconColor: const Color(0xFF64748B),
                            iconBackground: const Color(0xFFF1F5F9),
                            title: 'Daftar Perusahaan & Cabang',
                            subtitle: readyState == null
                                ? 'Kelola entitas bisnis terhubung'
                                : '${readyState.availableContexts.length} entitas bisnis terhubung',
                            badge: readyState == null
                                ? null
                                : '${readyState.availableContexts.length} Entitas',
                            onTap: () => context.pushNamed(
                              'memberList',
                              extra: {'initialTabIndex': 1},
                            ),
                          ),

                          if (FeatureFlags.allowCompanyRegistration)
                            CustomerMenuItem(
                              icon: Icons.add_rounded,
                              iconColor: AppColors.primaryColor,
                              iconBackground: const Color(0xFFFEF2F2),
                              title: 'Tambah / Gabung Perusahaan Baru',
                              subtitle:
                                  'Registrasi cabang atau gabung kode entitas',
                              onTap: () =>
                                  context.pushNamed('companySelection'),
                            ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      CustomerMenuSection(
                        title: 'Transaksi',
                        items: [
                          CustomerMenuItem(
                            icon: Icons.assignment_outlined,
                            iconColor: const Color(0xFF2563EB),
                            iconBackground: const Color(0xFFEFF6FF),
                            title: 'Pesanan',
                            subtitle: 'Riwayat & status pesanan berjalan',
                            onTap: () => _openOrders(context),
                          ),

                          CustomerMenuItem(
                            icon: Icons.receipt_long_outlined,
                            iconColor: const Color(0xFF059669),
                            iconBackground: const Color(0xFFECFDF5),
                            title: 'Tagihan',
                            subtitle: 'Tagihan, faktur & status pembayaran',
                            onTap: () => _openInvoices(context),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NoCompanyCard extends StatelessWidget {
  const _NoCompanyCard({required this.isLoading, required this.onAddCompany});

  final bool isLoading;
  final VoidCallback onAddCompany;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: AppCardStyles.major,

      child: isLoading
          ? const _CompanyCardSkeleton()
          : Column(
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  color: Color(0xFF94A3B8),
                  size: 32,
                ),

                const SizedBox(height: 8),

                Text(
                  FeatureFlags.allowCompanyRegistration
                      ? 'Belum ada perusahaan aktif'
                      : 'Akun Anda belum terdaftar di perusahaan mana pun',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  FeatureFlags.allowCompanyRegistration
                      ? 'Tambahkan atau hubungkan perusahaan untuk mulai bertransaksi.'
                      : 'Silakan hubungi admin perusahaan agar akun Anda dapat didaftarkan.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
                if (FeatureFlags.allowCompanyRegistration) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: onAddCompany,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Hubungkan Perusahaan'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _CompanyCardSkeleton extends StatelessWidget {
  const _CompanyCardSkeleton();

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: Colors.grey[300]!,
    highlightColor: Colors.grey[100]!,
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 180,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 110,
                height: 9,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CompanyErrorCard extends StatelessWidget {
  const _CompanyErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
    decoration: AppCardStyles.major,
    child: Column(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF1F2),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.cloud_off_outlined,
            color: AppColors.primaryColor,
            size: 28,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Perusahaan Belum Dapat Dimuat',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Periksa koneksi lalu coba kembali.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF64748B), fontSize: 11, height: 1.4),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Coba Lagi'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryColor,
            side: const BorderSide(color: AppColors.primaryColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
      ],
    ),
  );
}
