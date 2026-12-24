import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/widgets/company_picker_sheet.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

const _salesOrderStatusLabels = <String, String>{
  'partially_delivered': 'Terkirim Sebagian',
  'not_delivered': 'Belum Terkirim',
  'delivered': 'Sudah Terkirim',
};

class SalesOrderSummaryPage extends StatefulWidget {
  const SalesOrderSummaryPage({super.key});

  @override
  State<SalesOrderSummaryPage> createState() => _SalesOrderSummaryPageState();
}

class _SalesOrderSummaryPageState extends State<SalesOrderSummaryPage> {
  static const _pageBackground = Color(0xFFF6F7F9);
  static const _allFilter = '__all__';

  final _service = SalesOrderService();
  SalesOrderOverviewData? _data;
  String? _selectedBranch;
  String? _selectedStatus;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.loadOverview();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Data pesanan belum dapat dimuat.';
      });
    }
  }

  List<SalesOrder> _scopeOrders(CustomerContext? scope) {
    if (scope == null) return const [];
    return (_data?.orders ?? const [])
        .where(
          (order) => switch (scope.refType) {
            CustomerScopeType.gpid => order.gpid == scope.refId,
            CustomerScopeType.gcid => order.companyId == scope.refId,
            CustomerScopeType.bcid => order.bcid == scope.refId,
          },
        )
        .toList(growable: false);
  }

  List<String> _branches(CustomerContext? scope) {
    final values = _scopeOrders(
      scope,
    ).map((order) => order.branch).toSet().toList();
    values.sort();
    return values;
  }

  List<SalesOrder> _visibleOrders(CustomerContext? scope) => _scopeOrders(scope)
      .where(
        (order) =>
            (_selectedBranch == null || order.branch == _selectedBranch) &&
            (_selectedStatus == null || order.status == _selectedStatus),
      )
      .toList(growable: false);

  Future<void> _pickCompany() async {
    final cubit = context.read<ActiveCompanyCubit>();
    final before = cubit.state is ActiveCompanyReady
        ? (cubit.state as ActiveCompanyReady).activeContext?.identity
        : null;
    await showCompanyPickerDialog(context);
    if (!mounted) return;
    final after = cubit.state is ActiveCompanyReady
        ? (cubit.state as ActiveCompanyReady).activeContext?.identity
        : null;
    if (before == after) return;
    setState(() {
      _selectedBranch = null;
      _selectedStatus = null;
    });
  }

  Future<void> _pickBranch(CustomerContext? scope) async {
    final selected = await _showPicker<String>(
      title: 'Pilih Cabang',
      values: <String>[_allFilter, ..._branches(scope)],
      selected: _selectedBranch ?? _allFilter,
      label: (branch) => branch == _allFilter ? 'Semua Cabang' : branch,
    );
    if (!mounted || selected == null) return;
    final value = selected == _allFilter ? null : selected;
    if (value == _selectedBranch) return;
    setState(() => _selectedBranch = value);
  }

  Future<void> _pickStatus() async {
    final selected = await _showPicker<String>(
      title: 'Pilih Status',
      values: <String>[_allFilter, ..._salesOrderStatusLabels.keys],
      selected: _selectedStatus ?? _allFilter,
      label: (status) => status == _allFilter
          ? 'Semua Status'
          : _salesOrderStatusLabels[status] ?? status,
    );
    if (!mounted || selected == null) return;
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
    final companyState = context.watch<ActiveCompanyCubit>().state;
    final scope = companyState is ActiveCompanyReady
        ? companyState.activeContext
        : null;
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
    if (_loading || companyState is ActiveCompanyLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }
    if (_error != null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.cloud_off_rounded,
            title: 'Pesanan belum dapat dimuat',
            message: _error!,
            actionLabel: 'Coba Lagi',
            onAction: _load,
          ),
        ),
      );
    }
    if (scope == null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.business_outlined,
            title: 'Perusahaan belum dipilih',
            message: 'Pilih perusahaan aktif untuk melihat rincian pesanan.',
            actionLabel: 'Pilih Perusahaan',
            onAction: _pickCompany,
          ),
        ),
      );
    }

    final orders = _visibleOrders(scope);
    final total = orders.fold<double>(
      0,
      (value, order) => value + order.grandTotal,
    );
    return RefreshIndicator(
      color: AppColors.primaryColor,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _CompanyCard(scope: scope, onChange: _pickCompany),
          const SizedBox(height: 14),
          _TotalCard(total: total),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _FilterField(
                  label: 'Cabang',
                  value: _selectedBranch ?? 'Semua Cabang',
                  onTap: () => _pickBranch(scope),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _FilterField(
                  label: 'Status',
                  value: _selectedStatus == null
                      ? 'Semua Status'
                      : _salesOrderStatusLabels[_selectedStatus]!,
                  onTap: _pickStatus,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Pesanan Anda', style: _textStyle(13, FontWeight.w700)),
          const SizedBox(height: 8),
          if (orders.isEmpty)
            const _InlineEmptyState()
          else
            for (var index = 0; index < orders.length; index++) ...[
              _OrderCard(
                order: orders[index],
                onTap: () => _openDetail(orders[index]),
              ),
              if (index != orders.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  void _openDetail(SalesOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SalesOrderDetailPage(salesOrder: order.toDetailMap()),
      ),
    );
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
    final value = _rupiah(total);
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
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(
                          10,
                          FontWeight.w600,
                          AppColors.primaryColor,
                        ),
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
    'delivered' => (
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
