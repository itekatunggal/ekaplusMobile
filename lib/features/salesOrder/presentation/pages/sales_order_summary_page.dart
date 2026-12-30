import 'dart:async';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/widgets/company_picker_sheet.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_detail_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_erp_session.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:ekaplus_ekatunggal/features/customer/presentation/widgets/transaction_overview_widgets.dart';

const _salesOrderStatusLabels = <String, String>{
  'To Deliver and Bill': 'Pengiriman & Tagihan',
  'To Deliver': 'Menunggu Pengiriman',
  'To Bill': 'Menunggu Tagihan',
  'Completed': 'Selesai',
  'Closed': 'Ditutup',
  'partially_delivered': 'Terkirim Sebagian',
  'not_delivered': 'Belum Terkirim',
  'delivered': 'Sudah Terkirim',
};

class SalesOrderSummaryPage extends StatefulWidget {
  const SalesOrderSummaryPage({
    super.key,
    this.service = const CustomerTransactions(),
    this.detailService = const SalesOrderDetailService(),
  });
  final CustomerTransactions service;
  final SalesOrderDetailService detailService;

  @override
  State<SalesOrderSummaryPage> createState() => _SalesOrderSummaryPageState();
}

class _SalesOrderSummaryPageState extends State<SalesOrderSummaryPage> {
  static const _pageBackground = Color(0xFFF6F7F9);
  static const _allFilter = '__all__';

  String? _selectedStatus;
  late final StreamSubscription<ActiveCompanyState> _subscription;
  CustomerContext? scope;
  SalesOrderErpSession? _detailSession;
  SalesOrderOverviewData? data;
  bool loading = false;
  String? error;
  int _version = 0;
  final _scroll = ScrollController();
  late DateTime _queryDate;
  int _page = 1;
  bool _loadingMore = false;
  bool _nextPageFailed = false;
  final _branches = <int, String>{};
  Set<int> _selected = {};
  String get branchLabel => _selected.isEmpty
      ? 'Semua Cabang'
      : _selected.map((id) => _branches[id] ?? 'Cabang $id').join(', ');

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    final cubit = context.read<ActiveCompanyCubit>();
    _subscription = cubit.stream.listen(_changed);
    _changed(cubit.state);
  }

  @override
  void dispose() {
    _detailSession?.close();
    _subscription.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _changed(ActiveCompanyState state) {
    final nextScope = state is ActiveCompanyReady ? state.activeContext : null;
    if (scope != nextScope) _detailSession?.close();
    scope = nextScope;
    _branches.clear();
    _selected = {};
    _selectedStatus = null;
    load();
  }

  Future<void> load() async {
    final version = ++_version;
    _queryDate = DateTime.now();
    final customer = scope;
    final cubit = context.read<ActiveCompanyCubit>();
    setState(() {
      data = null;
      _page = 1;
      _loadingMore = false;
      _nextPageFailed = false;
      loading = customer != null;
      error = cubit.state is ActiveCompanyError
          ? 'Perusahaan aktif gagal dimuat.'
          : null;
    });
    if (customer == null) return;
    try {
      final result = await widget.service.loadOrderPage(
        customer,
        today: _queryDate,
        page: 1,
        branches: _selected,
        cancelled: () => !mounted || version != _version,
      );
      if (!mounted || version != _version) return;
      if (_selected.isEmpty) _branches.clear();
      _branches.addAll(result.branches);
      setState(() {
        data = result;
        loading = false;
      });
    } catch (failure) {
      if (!mounted || version != _version) return;
      final message = switch (failure) {
        UnauthorizedException() =>
          'Sesi login berakhir. Silakan masuk kembali.',
        NetworkException() => 'Periksa koneksi internet Anda, lalu coba lagi.',
        TimeoutException() =>
          'Server terlalu lama merespons. Silakan coba lagi.',
        ServerException(statusCode: 403) =>
          'Akun Anda tidak memiliki akses ke pesanan perusahaan ini.',
        ServerException(:final statusCode) =>
          'Server gagal memuat pesanan (HTTP ${statusCode ?? '-'}).',
        FormatException(:final message) => message,
        _ => 'Data transaksi belum dapat dimuat.',
      };
      if (kDebugMode) {
        debugPrint('Rincian Pesanan (${customer.refType.name}): $message');
      }
      setState(() {
        loading = false;
        error = message;
      });
    }
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 300 && !_nextPageFailed) {
      unawaited(_loadMore());
    }
  }

  Future<void> _loadMore() async {
    final current = data;
    final customer = scope;
    if (customer == null ||
        current == null ||
        !current.hasNext ||
        _loadingMore) {
      return;
    }
    final version = _version;
    final nextPage = _page + 1;
    setState(() {
      _loadingMore = true;
      _nextPageFailed = false;
    });
    try {
      final result = await widget.service.loadOrderPage(
        customer,
        today: _queryDate,
        page: nextPage,
        branches: _selected,
        cancelled: () => !mounted || version != _version,
      );
      if (!mounted || version != _version) return;
      final orders = {
        for (final order in current.orders)
          (order.branchId, order.transactionNo): order,
      };
      for (final order in result.orders) {
        orders.putIfAbsent((order.branchId, order.transactionNo), () => order);
      }
      _branches.addAll(result.branches);
      setState(() {
        _page = nextPage;
        _loadingMore = false;
        data = SalesOrderOverviewData(
          orders: orders.values.toList(growable: false),
          branches: _branches,
          grandTotal: current.grandTotal,
          partial: current.partial || result.partial,
          hasNext: result.hasNext,
        );
      });
    } catch (_) {
      if (!mounted || version != _version) return;
      setState(() {
        _loadingMore = false;
        _nextPageFailed = true;
      });
    }
  }

  Future<void> retry() =>
      context.read<ActiveCompanyCubit>().state is ActiveCompanyError
      ? context.read<ActiveCompanyCubit>().refreshCompanies()
      : load();

  Future<void> pickCompany() async {
    await showCompanyPickerDialog(context);
  }

  Future<void> pickBranch() async {
    final version = _version;
    final result = await showTransactionBranchPicker(
      context,
      branches: _branches,
      selected: _selected,
    );
    if (!mounted || version != _version || result == null) return;
    await _applyBranches(result);
  }

  Future<void> _applyBranches(Set<int> selected) async {
    if (setEquals(_selected, selected)) return;
    _selected = selected;
    _selectedStatus = null;
    await load();
  }

  Future<void> _pickStatus() async {
    final version = _version;
    final selected = await _showPicker<String>(
      title: 'Pilih Status',
      values: <String>[
        _allFilter,
        ...{
          if (data!.hasNext) ...CustomerTransactionType.salesOrder.statuses,
          ...data!.orders.map((order) => order.status),
        },
      ],
      selected: _selectedStatus ?? _allFilter,
      label: (status) => status == _allFilter
          ? 'Semua Status'
          : _salesOrderStatusLabels[status] ?? status,
    );
    if (!mounted || version != _version || selected == null) return;
    final value = selected == _allFilter ? null : selected;
    if (value == _selectedStatus) return;
    setState(() => _selectedStatus = value);
  }

  Future<T?> _showPicker<T>({
    required String title,
    required List<T> values,
    required T? selected,
    required String Function(T value) label,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(title, style: _textStyle(15, FontWeight.w700)),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: values.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                itemBuilder: (_, index) {
                  final value = values[index];
                  final active = value == selected;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    minVerticalPadding: 10,
                    title: Text(
                      label(value),
                      style: _textStyle(
                        11.5,
                        active ? FontWeight.w700 : FontWeight.w500,
                        active
                            ? AppColors.primaryColor
                            : const Color(0xFF334155),
                      ),
                    ),
                    trailing: active
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primaryColor,
                            size: 20,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(value),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final companyState = context.read<ActiveCompanyCubit>().state;
    return CustomHeaderScaffold(
      title: 'Rincian Pesanan',
      showBackButton: true,
      headerHeight: 160,
      contentTop: 124,
      backgroundColor: _pageBackground,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _buildBody(scope, companyState),
        ),
      ),
    );
  }

  Widget _buildBody(CustomerContext? scope, ActiveCompanyState companyState) {
    if (loading || companyState is ActiveCompanyLoading) {
      return const CustomerTransactionsLoading(label: 'Memuat pesanan');
    }
    if (error != null) {
      return RefreshIndicator.noSpinner(
        onRefresh: retry,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.cloud_off_rounded,
            title: 'Pesanan belum dapat dimuat',
            message: error!,
            actionLabel: 'Coba Lagi',
            onAction: retry,
          ),
        ),
      );
    }
    if (scope == null) {
      return RefreshIndicator.noSpinner(
        onRefresh: retry,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.business_outlined,
            title: 'Perusahaan belum dipilih',
            message: 'Pilih perusahaan aktif untuk melihat rincian pesanan.',
            actionLabel: 'Pilih Perusahaan',
            onAction: pickCompany,
          ),
        ),
      );
    }

    final orders = data!.orders
        .where(
          (order) => _selectedStatus == null || order.status == _selectedStatus,
        )
        .toList();
    final hasNext = data!.hasNext;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CompanyCard(scope: scope, onChange: pickCompany),
        if (data!.partial)
          const Text('Sebagian cabang belum mengirim data pesanan.'),
        const SizedBox(height: 14),
        _TotalCard(total: data!.grandTotal),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _FilterField(
                key: const ValueKey('sales-order-branch-filter'),
                label: 'Cabang',
                value: branchLabel,
                overflowValue: _selected.isEmpty
                    ? null
                    : '${_selected.length} cabang..',
                onTap: pickBranch,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FilterField(
                label: 'Status',
                value: _selectedStatus == null
                    ? 'Semua Status'
                    : _salesOrderStatusLabels[_selectedStatus] ??
                          _selectedStatus!,
                onTap: _pickStatus,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Pesanan Anda', style: _textStyle(13, FontWeight.w700)),
        const SizedBox(height: 8),
      ],
    );
    final showEmpty = orders.isEmpty && !hasNext;
    return RefreshIndicator.noSpinner(
      onRefresh: retry,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        itemCount: 1 + orders.length + (hasNext || showEmpty ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) return header;
          if (showEmpty) return const _InlineEmptyState();
          if (index <= orders.length) {
            final order = orders[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OrderCard(order: order, onTap: () => _openDetail(order)),
            );
          }
          if (_loadingMore) {
            return const TransactionNextPageLoading(
              label: 'Memuat pesanan berikutnya',
              height: 84,
            );
          }
          return Center(
            child: TextButton(
              onPressed: _loadMore,
              child: Text(
                _nextPageFailed ? 'Coba Lagi' : 'Muat Pesanan Berikutnya',
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDetail(SalesOrder order) async {
    final customer = scope;
    if (customer == null) return;
    final overview = order.toDetailMap();
    final companyCubit = context.read<ActiveCompanyCubit>();
    bool isCurrent() {
      final state = companyCubit.state;
      return mounted &&
          state is ActiveCompanyReady &&
          state.activeContext == customer;
    }

    final session = widget.detailService.openSession(order, isCurrent);
    _detailSession = session;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SalesOrderDetailPage(
            salesOrder: overview,
            reloadOnOpen: true,
            erpSession: session,
            reload: () async {
              final detail = await session.loadOrder();
              return {
                ...overview,
                ...detail.toDetailMap(),
                'summaryOnly': false,
              };
            },
          ),
        ),
      );
    } finally {
      session.close();
      if (identical(_detailSession, session)) _detailSession = null;
    }
  }
}

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({required this.scope, required this.onChange});

  final CustomerContext scope;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppCardStyles.major.copyWith(
        border: Border.all(color: AppColors.primaryColor),
      ),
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
            child: const Icon(
              Icons.apartment_rounded,
              color: AppColors.primaryColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PERUSAHAAN ANDA',
                  style: _textStyle(
                    9.5,
                    FontWeight.w700,
                    const Color(0xFF0F172A),
                  ).copyWith(letterSpacing: .25),
                ),
                const SizedBox(height: 2),
                Text(
                  scope.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(10, FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onChange,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.primaryColor,
              side: const BorderSide(color: AppColors.primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              textStyle: _textStyle(10, FontWeight.w600),
            ),
            child: const Text('Ganti'),
          ),
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    final value = _formatOrderTotal(total);
    return AppBalanceCard(
      label: 'TOTAL PESANAN',
      value: value,
      semanticLabel: 'Total pesanan, $value',
      size: AppBalanceCardSize.compact,
    );
  }
}

class _FilterField extends StatelessWidget {
  const _FilterField({
    super.key,
    required this.label,
    required this.value,
    this.overflowValue,
    required this.onTap,
  });

  final String label;
  final String value;
  final String? overflowValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final valueStyle = _textStyle(10, FontWeight.w600, AppColors.primaryColor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(label, style: _textStyle(9, FontWeight.w700)),
        ),
        const SizedBox(height: 6),
        Material(
          color: const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 38,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TransactionFilterValue(
                        value: value,
                        overflowValue: overflowValue,
                        style: valueStyle,
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryColor,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final SalesOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = _statusColors(order.status);
    return Container(
      decoration: AppCardStyles.compact.copyWith(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F172A),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SO–Ekatunggal–${_titleCase(order.branch)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _textStyle(
                              8.5,
                              FontWeight.w500,
                              const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  order.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _textStyle(10.5, FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 1,
                                height: 12,
                                color: const Color(0xFFE2E8F0),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _date(order.transactionDate),
                                style: _textStyle(
                                  8.5,
                                  FontWeight.w500,
                                  const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.primaryColor,
                      size: 18,
                    ),
                  ],
                ),
              ),
              Container(
                color: colors.background,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                height: 28,
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.foreground,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _salesOrderStatusLabels[order.status] ?? order.status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(
                          9.5,
                          FontWeight.w700,
                          colors.foreground,
                        ),
                      ),
                    ),
                    Text(
                      _rupiah(order.grandTotal),
                      style: _textStyle(
                        9.5,
                        FontWeight.w700,
                        AppColors.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineEmptyState extends StatelessWidget {
  const _InlineEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppCardStyles.major,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            color: Color(0xFF94A3B8),
            size: 30,
          ),
          const SizedBox(height: 10),
          Text(
            'Pesanan tidak ditemukan',
            style: _textStyle(13, FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Ubah pilihan cabang atau status untuk melihat pesanan lain.',
            textAlign: TextAlign.center,
            style: _textStyle(11, FontWeight.w400, const Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        decoration: AppCardStyles.major,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: const Color(0xFF94A3B8)),
            const SizedBox(height: 10),
            Text(title, style: _textStyle(13, FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _textStyle(11, FontWeight.w400, const Color(0xFF64748B)),
            ),
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 14),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

({Color background, Color foreground}) _statusColors(String status) {
  return switch (status) {
    'Completed' || 'delivered' => (
      background: const Color(0xFFECFDF5),
      foreground: const Color(0xFF059669),
    ),
    'partially_delivered' => (
      background: const Color(0xFFEFF6FF),
      foreground: const Color(0xFF2563EB),
    ),
    _ => (
      background: const Color(0xFFFFFBEB),
      foreground: const Color(0xFFD97706),
    ),
  };
}

TextStyle _textStyle(
  double size,
  FontWeight weight, [
  Color color = const Color(0xFF1E293B),
]) {
  return TextStyle(
    fontFamily: AppFonts.primaryFont,
    fontSize: size,
    fontWeight: weight,
    color: color,
  );
}

String _rupiah(double value) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
).format(value);

String _formatOrderTotal(double total) {
  final notation = total.abs().toString().split('e');
  final mantissa = notation.first.split('.');
  final exponent = notation.length == 2 ? int.parse(notation.last) : 0;
  final decimalPosition = mantissa.first.length + exponent;
  final digits = mantissa.join();
  final padded = digits
      .padRight(decimalPosition, '0')
      .padLeft(digits.length - decimalPosition + 1, '0');
  final split = decimalPosition < 1 ? 1 : decimalPosition;
  final whole = padded
      .substring(0, split)
      .replaceAll(RegExp(r'\B(?=(?:\d{3})+$)'), '.');
  final fraction = padded.substring(split).replaceFirst(RegExp(r'0+$'), '');
  final sign = total < 0 ? '-' : '';
  return fraction.isEmpty ? '${sign}Rp $whole' : '${sign}Rp $whole,$fraction';
}

String _date(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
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
  return '${parsed.day.toString().padLeft(2, '0')} '
      '${months[parsed.month - 1]} ${parsed.year}';
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  final lower = value.toLowerCase();
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}
