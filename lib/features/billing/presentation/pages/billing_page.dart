import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart';
import 'package:ekaplus_ekatunggal/features/customer/presentation/widgets/transaction_overview_widgets.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/pages/billing_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/widgets/company_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class BillingPage extends StatefulWidget {
  const BillingPage({super.key, this.service = const BillingService()});

  final BillingService service;

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  static const _background = Color(0xFFF6F7F9);
  late final StreamSubscription<ActiveCompanyState> _subscription;
  CustomerContext? _scope;
  BillingOverviewData? _data;
  final _branches = <int, String>{};
  Set<int> _selected = {};
  String? _error;
  bool _loading = false;
  int _version = 0;
  final _scroll = ScrollController();
  late DateTime _queryDate;
  int _page = 1;
  bool _loadingMore = false;
  bool _nextPageFailed = false;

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
    _subscription.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _changed(ActiveCompanyState state) {
    _scope = state is ActiveCompanyReady ? state.activeContext : null;
    _branches.clear();
    _selected = {};
    _load();
  }

  Future<void> _load() async {
    final version = ++_version;
    _queryDate = DateTime.now();
    final scope = _scope;
    final companyState = context.read<ActiveCompanyCubit>().state;
    setState(() {
      _data = null;
      _page = 1;
      _loadingMore = false;
      _nextPageFailed = false;
      _loading = scope != null;
      _error = companyState is ActiveCompanyError
          ? 'Perusahaan aktif gagal dimuat.'
          : null;
    });
    if (scope == null) return;
    try {
      final result = await widget.service.loadPage(
        scope,
        today: _queryDate,
        page: 1,
        branches: _selected,
        cancelled: () => !mounted || version != _version,
      );
      if (!mounted || version != _version) return;
      if (_selected.isEmpty) _branches.clear();
      _branches.addAll(result.branches);
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (failure) {
      if (!mounted || version != _version) return;
      setState(() {
        _loading = false;
        _error = switch (failure) {
          UnauthorizedException() =>
            'Sesi login berakhir. Silakan masuk kembali.',
          NetworkException() =>
            'Periksa koneksi internet Anda, lalu coba lagi.',
          TimeoutException() =>
            'Server terlalu lama merespons. Silakan coba lagi.',
          ServerException(statusCode: 403) =>
            'Akun Anda tidak memiliki akses ke tagihan perusahaan ini.',
          ServerException(:final statusCode) =>
            'Server gagal memuat tagihan (HTTP ${statusCode ?? '-'}).',
          FormatException(:final message) => message,
          _ => 'Data tagihan belum dapat dimuat.',
        };
      });
    }
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 300 && !_nextPageFailed) {
      unawaited(_loadMore());
    }
  }

  Future<void> _loadMore() async {
    final current = _data;
    final customer = _scope;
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
      final result = await widget.service.loadPage(
        customer,
        today: _queryDate,
        page: nextPage,
        branches: _selected,
        cancelled: () => !mounted || version != _version,
      );
      if (!mounted || version != _version) return;
      final invoices = {
        for (final invoice in current.invoices)
          (invoice.branchId, invoice.transactionNo): invoice,
      };
      for (final invoice in result.invoices) {
        invoices.putIfAbsent((
          invoice.branchId,
          invoice.transactionNo,
        ), () => invoice);
      }
      _branches.addAll(result.branches);
      setState(() {
        _page = nextPage;
        _loadingMore = false;
        _data = BillingOverviewData(
          asOfDate: current.asOfDate,
          invoices: invoices.values.toList(growable: false),
          branches: _branches,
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

  Future<void> _retry() =>
      context.read<ActiveCompanyCubit>().state is ActiveCompanyError
      ? context.read<ActiveCompanyCubit>().refreshCompanies()
      : _load();

  Future<void> _pickCompany() async {
    await showCompanyPickerDialog(context);
  }

  Future<void> _pickBranch() async {
    final version = _version;
    final branches = await showTransactionBranchPicker(
      context,
      branches: _branches,
      selected: _selected,
    );
    if (!mounted || version != _version || branches == null) return;
    await _applyBranches(branches);
  }

  Future<void> _applyBranches(Set<int> branches) async {
    if (setEquals(branches, _selected)) return;
    _selected = branches;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final companyState = context.read<ActiveCompanyCubit>().state;
    return CustomHeaderScaffold(
      title: 'Tagihan Anda',
      showBackButton: true,
      headerHeight: 160,
      contentTop: 124,
      backgroundColor: _background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _buildBody(_scope, companyState),
        ),
      ),
    );
  }

  Widget _buildBody(CustomerContext? scope, ActiveCompanyState companyState) {
    if (_loading || companyState is ActiveCompanyLoading) {
      return const CustomerTransactionsLoading(
        label: 'Memuat tagihan',
        invoice: true,
      );
    }
    if (_error != null) {
      return RefreshIndicator.noSpinner(
        onRefresh: _retry,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.cloud_off_rounded,
            title: 'Tagihan belum dapat dimuat',
            message: _error!,
            actionLabel: 'Coba Lagi',
            onAction: _retry,
          ),
        ),
      );
    }
    if (scope == null) {
      return RefreshIndicator.noSpinner(
        onRefresh: _retry,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.business_outlined,
            title: 'Perusahaan belum dipilih',
            message: 'Pilih perusahaan aktif untuk melihat dokumen tagihan.',
            actionLabel: 'Pilih Perusahaan',
            onAction: _pickCompany,
          ),
        ),
      );
    }

    final result = _data!;
    final invoices = result.invoices;
    final total = invoices.fold<double>(
      0,
      (value, invoice) => value + invoice.outstandingAmount,
    );
    final overdue = invoices
        .where((invoice) => _isOverdue(invoice, result.asOfDate))
        .fold<double>(0, (value, invoice) => value + invoice.outstandingAmount);
    final dueSoon = invoices
        .where((invoice) => _isDueSoon(invoice, result.asOfDate))
        .fold<double>(0, (value, invoice) => value + invoice.outstandingAmount);
    final incomplete = result.hasNext || result.partial;
    final balanceLabel = incomplete ? 'TOTAL TAGIHAN DIMUAT' : 'TOTAL TAGIHAN';
    final settled =
        !incomplete &&
        invoices.isNotEmpty &&
        invoices.every((invoice) => invoice.isPaid);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CompanyCard(scope: scope, onChange: _pickCompany),
        if (result.partial)
          const Text(
            'Sebagian cabang belum mengirim data. Total hanya mencakup tagihan yang dimuat.',
          ),
        const SizedBox(height: 10),
        AppBalanceCard(
          label: balanceLabel,
          value: _rupiah(total),
          semanticLabel: '$balanceLabel ${_rupiah(total)}',
          tone: settled ? AppBalanceCardTone.success : AppBalanceCardTone.brand,
          footer: settled
              ? Text(
                  'Semua tagihan sudah lunas',
                  style: _textStyle(
                    9,
                    FontWeight.w700,
                    const Color(0xFF0A5A24),
                  ),
                )
              : _BalanceFooter(overdue: overdue, dueSoon: dueSoon),
        ),
        const SizedBox(height: 18),
        Text('Dokumen Tagihan', style: _textStyle(13, FontWeight.w700)),
        const SizedBox(height: 9),
        _BranchFilterField(
          value: _selected.isEmpty
              ? 'Semua Cabang'
              : _selected.map((id) => _branches[id] ?? 'Cabang $id').join(', '),
          overflowValue: _selected.isEmpty
              ? null
              : '${_selected.length} cabang..',
          onTap: _pickBranch,
        ),
        const SizedBox(height: 10),
      ],
    );
    final showEmpty = invoices.isEmpty && !result.hasNext;
    return RefreshIndicator.noSpinner(
      onRefresh: _retry,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        itemCount: 1 + invoices.length + (result.hasNext || showEmpty ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) return header;
          if (showEmpty) return const _InlineEmptyState();
          if (index <= invoices.length) {
            final invoice = invoices[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _InvoiceCard(
                invoice: invoice,
                asOfDate: result.asOfDate,
                onTap: () => _openDetail(invoice),
              ),
            );
          }
          if (_loadingMore) {
            return const TransactionNextPageLoading(
              label: 'Memuat tagihan berikutnya',
              height: 66,
            );
          }
          return Center(
            child: TextButton(
              onPressed: _loadMore,
              child: Text(
                _nextPageFailed ? 'Coba Lagi' : 'Muat Tagihan Berikutnya',
              ),
            ),
          );
        },
      ),
    );
  }

  void _openDetail(BillingInvoice invoice) {
    final scope = _scope!;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BillingDetailPage(
          invoice: invoice,
          reload: () async {
            if (!mounted || _scope != scope) {
              throw StateError('Perusahaan berubah');
            }
            final result = await widget.service.loadOverview(
              scope,
              branches: {invoice.branchId},
              cancelled: () => !mounted || _scope != scope,
            );
            return result.invoices.singleWhere(
              (item) =>
                  item.branchId == invoice.branchId &&
                  item.transactionNo == invoice.transactionNo,
            );
          },
        ),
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

class _BalanceFooter extends StatelessWidget {
  const _BalanceFooter({required this.overdue, required this.dueSoon});
  final double overdue;
  final double dueSoon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(height: 1, color: const Color(0x99FFFFFF)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _BalanceMetric(label: 'Sudah jatuh tempo', value: overdue),
            ),
            Container(width: 1, height: 34, color: const Color(0x99FFFFFF)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _BalanceMetric(
                  label: 'Akan jatuh tempo',
                  value: dueSoon,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BalanceMetric extends StatelessWidget {
  const _BalanceMetric({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _textStyle(9, FontWeight.w600, Colors.white)),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          _rupiah(value),
          style: _textStyle(14, FontWeight.w700, Colors.white),
        ),
      ),
    ],
  );
}

class _BranchFilterField extends StatelessWidget {
  const _BranchFilterField({
    required this.value,
    this.overflowValue,
    required this.onTap,
  });
  final String value;
  final String? overflowValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 2),
        child: Text('Cabang', style: _textStyle(9.5, FontWeight.w700)),
      ),
      const SizedBox(height: 6),
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 50,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE2E8F0)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.storefront_rounded,
                  size: 19,
                  color: AppColors.primaryColor,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: TransactionFilterValue(
                    value: value,
                    overflowValue: overflowValue,
                    style: _textStyle(11, FontWeight.w600),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 19,
                  color: Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.asOfDate,
    required this.onTap,
  });
  final BillingInvoice invoice;
  final DateTime asOfDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final settled = invoice.isPaid;
    final overdue = _isOverdue(invoice, asOfDate);
    final days = invoice.dueDate == null
        ? 0
        : invoice.dueDate!.difference(asOfDate).inDays;
    final dueLabel = invoice.dueDate == null
        ? 'Jatuh tempo belum tersedia'
        : settled
        ? 'Jatuh tempo ${_date(invoice.dueDate)}'
        : overdue
        ? 'Lewat ${days.abs()} hari'
        : days == 0
        ? 'Jatuh tempo hari ini'
        : 'Jatuh tempo ${_date(invoice.dueDate)}';
    return Container(
      decoration: AppCardStyles.compact.copyWith(
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE9ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    color: AppColors.primaryColor,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice.invoiceNumber,
                        style: _textStyle(10.5, FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dueLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(
                          8,
                          overdue ? FontWeight.w700 : FontWeight.w500,
                          overdue
                              ? AppColors.primaryColor
                              : const Color(0xFF64748B),
                        ),
                      ),
                      ...[
                        const SizedBox(height: 1),
                        Text(
                          [
                            invoice.branchCity,
                            invoice.statusLabel,
                          ].where((value) => value.isNotEmpty).join(' ? '),
                          style: _textStyle(
                            8,
                            FontWeight.w700,
                            settled
                                ? const Color(0xFF16803C)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _rupiah(
                    invoice.isOutstanding
                        ? invoice.outstandingAmount
                        : invoice.grandTotal,
                  ),
                  style: _textStyle(9, FontWeight.w700, AppColors.primaryColor),
                ),
                const SizedBox(width: 7),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 17,
                  color: AppColors.primaryColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineEmptyState extends StatelessWidget {
  const _InlineEmptyState();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: AppCardStyles.compact,
    child: Column(
      children: [
        const Icon(
          Icons.receipt_long_outlined,
          color: Color(0xFF94A3B8),
          size: 34,
        ),
        const SizedBox(height: 8),
        Text(
          'Tidak ada tagihan aktif.',
          style: _textStyle(11, FontWeight.w600),
        ),
      ],
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: _textStyle(14, FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _textStyle(10, FontWeight.w400, const Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    ),
  );
}

bool _isOverdue(BillingInvoice invoice, DateTime asOfDate) {
  final due = invoice.dueDate;
  return due != null && due.isBefore(asOfDate) && invoice.isOutstanding;
}

bool _isDueSoon(BillingInvoice invoice, DateTime asOfDate) {
  final due = invoice.dueDate;
  if (due == null || due.isBefore(asOfDate)) return false;
  return due.difference(asOfDate).inDays <= 7 && invoice.isOutstanding;
}

String _date(DateTime? date) =>
    date == null ? '-' : DateFormat('dd MMM yyyy', 'id_ID').format(date);

String _rupiah(double value) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
).format(value);

TextStyle _textStyle(
  double size,
  FontWeight weight, [
  Color color = const Color(0xFF0F172A),
]) => TextStyle(
  fontFamily: AppFonts.primaryFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.3,
);
