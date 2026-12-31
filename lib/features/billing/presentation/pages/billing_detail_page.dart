import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'dart:async';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart'
    show ServerException, UnauthorizedException;
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice_detail.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_erp_session.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_document_detail_page.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/widgets/billing_invoice_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BillingDetailPage extends StatefulWidget {
  const BillingDetailPage({
    super.key,
    required this.invoice,
    required this.service,
    required this.company,
    required this.scope,
    this.relatedName,
  });

  final BillingInvoice invoice;
  final BillingService service;
  final ActiveCompanyCubit company;
  final ActiveCompanyReady scope;
  final String? relatedName;

  @override
  State<BillingDetailPage> createState() => _BillingDetailPageState();
}

class _BillingDetailPageState extends State<BillingDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  BillingInvoiceDetail? _detail;
  BillingInvoiceDetail get _invoice => _detail!;
  String? _error;
  bool _loading = false;
  late final StreamSubscription<ActiveCompanyState> _subscription;
  SalesOrderErpSession? _orderSession;
  bool get _current =>
      mounted &&
      !widget.company.isClosed &&
      identical(widget.company.state, widget.scope);
  String get _name => widget.relatedName ?? widget.invoice.invoiceNumber;

  BillingPaymentHistory? _history;
  bool _loadingPayments = false;
  double? get _paymentTotal =>
      _loadingPayments || _paymentError != null ? null : _history?.total;
  String? _paymentError;

  void _loadSelectedTab() {
    if (_tabs.index >= 2 &&
        !_loading &&
        _detail != null &&
        _history == null &&
        _paymentError == null) {
      unawaited(_loadPayments());
    }
  }

  Future<void> _loadPayments() async {
    if (!_current || _loadingPayments || _detail == null) return;
    final invoice = _invoice;
    bool current() => _current && identical(invoice, _detail);
    setState(() {
      _loadingPayments = true;
      _paymentError = null;
    });
    try {
      final result = await widget.service.loadPayments(invoice, current);
      if (!current()) return;
      setState(() {
        if (result.complete || result.entries.isNotEmpty) _history = result;
        if (!result.complete) {
          _paymentError = result.entries.isEmpty
              ? 'Payment Entry gagal diverifikasi.'
              : 'Sebagian Payment Entry belum dapat diverifikasi.';
        }
      });
    } catch (error) {
      if (!current()) return;
      setState(
        () => _paymentError = switch (error) {
          SalesOrderApiException(statusCode: 401 || 403) ||
          ServerException(statusCode: 401 || 403) ||
          UnauthorizedException() => 'Akses Payment Entry ditolak.',
          TimeoutException() =>
            'Permintaan Payment Entry melewati batas waktu.',
          _ => 'Riwayat Payment Entry gagal dimuat.',
        },
      );
    } finally {
      if (current()) setState(() => _loadingPayments = false);
    }
  }

  Future<void> _refresh() async {
    if (_loading || !_current) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.service.loadDetail(
        widget.invoice,
        _name,
        () => _current,
      );
      if (!_current) return;
      final reloadPayments =
          _tabs.index >= 2 ||
          _history != null ||
          _loadingPayments ||
          _paymentError != null;
      setState(() {
        if (_detail?.seller != result.seller ||
            _detail?.partyCurrency != result.partyCurrency ||
            _detail?.currency != result.currency) {
          _history = null;
        }
        _detail = result;
        _loadingPayments = false;
        _paymentError = null;
      });
      if (reloadPayments) await _loadPayments();
    } catch (error) {
      if (!mounted || !_current) return;
      final code = switch (error) {
        SalesOrderApiException(:final statusCode) ||
        ServerException(:final statusCode) => statusCode,
        UnauthorizedException() => 401,
        _ => null,
      };
      final message = switch (code) {
        401 => 'Sesi berakhir. Silakan masuk kembali.',
        403 => 'Anda tidak memiliki akses ke tagihan ini.',
        404 => 'Tagihan tidak ditemukan.',
        _ when error is TimeoutException => 'Server terlalu lama merespons.',
        _ when error is FormatException =>
          'Data tagihan dari server tidak valid.',
        _ => 'Tagihan gagal dimuat. Periksa koneksi Anda.',
      };
      if (_detail == null) {
        setState(() => _error = message);
      } else {
        AppSnackbar.show(
          context,
          message: 'Pembaruan gagal. $message',
          type: AppSnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openOrder(String name) async {
    if (!_current || _orderSession != null) return;
    final order = SalesOrder.fromJson({
      'name': name,
      'customer': _invoice.customer,
      'customer_name': _invoice.companyName,
      'branch_id': widget.invoice.branchId,
      'city': _invoice.branchCity,
    });
    final session = SalesOrderErpSession(
      order: order,
      isCurrent: () => _current,
      client: widget.service.transactions.client,
      strictCustomer: true,
    );
    setState(() => _orderSession = session);
    try {
      final detail = await session.loadOrder();
      if (!mounted || !_current) return;
      Map<String, dynamic> withBranch(Map<String, dynamic> data) => {
        ...data,
        'branchId': order.branchId,
        'branch': order.branch,
      };
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SalesOrderDetailPage(
            salesOrder: withBranch(detail.toDetailMap()),
            erpSession: session,
            reload: () async =>
                withBranch((await session.loadOrder()).toDetailMap()),
          ),
        ),
      );
    } catch (_) {
      if (mounted && _current) {
        AppSnackbar.show(
          context,
          message: 'Pesanan gagal dimuat. Silakan coba lagi.',
          type: AppSnackbarType.error,
        );
      }
    } finally {
      session.close();
      if (mounted) setState(() => _orderSession = null);
    }
  }

  void _openDelivery(String name) {
    if (!_current) return;
    Future<Map<String, dynamic>> load() =>
        widget.service.loadDelivery(widget.invoice, name, () => _current);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamBuilder<ActiveCompanyState>(
          stream: widget.company.stream,
          builder: (_, _) => _current
              ? SalesOrderDeliveryNoteDetailPage(
                  document: {'document': name},
                  load: load,
                  reload: load,
                )
              : _changedScope(),
        ),
      ),
    );
  }

  void _openReturn(String name) {
    if (!_current || name == _name) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BillingDetailPage(
          key: ValueKey((widget.scope, widget.invoice.branchId, name)),
          invoice: widget.invoice,
          service: widget.service,
          company: widget.company,
          scope: widget.scope,
          relatedName: name,
        ),
      ),
    );
  }

  Widget _changedScope() => const CustomHeaderScaffold(
    title: 'Rincian Tagihan',
    showBackButton: true,
    body: Center(child: Text('Perusahaan aktif sudah berubah.')),
  );

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this)
      ..addListener(_loadSelectedTab);
    _subscription = widget.company.stream.listen((_) {
      if (mounted && !_current) {
        _orderSession?.close();
        setState(() {
          _detail = null;
          _history = null;
        });
      }
    });
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _subscription.cancel();
    _orderSession?.close();
    _tabs.removeListener(_loadSelectedTab);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_current) return _changedScope();
    if (_detail == null) {
      return CustomHeaderScaffold(
        title: 'Rincian Tagihan',
        showBackButton: true,
        body: Center(
          child: _error == null
              ? const AppPageLoading(
                  label: 'Memuat rincian tagihan',
                  heights: [104, 136, 50, 196, 148],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
        ),
      );
    }
    return CustomHeaderScaffold(
      title: 'Rincian Tagihan',
      showBackButton: true,
      headerHeight: 160,
      contentTop: 124,
      backgroundColor: const Color(0xFFF6F7F9),
      bodyPadding: EdgeInsets.zero,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _InvoiceOverviewCard(invoice: _invoice),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AppBalanceCard(
                  label: 'SISA TAGIHAN',
                  value: _money(
                    _invoice.outstandingAmount,
                    _invoice.partyCurrency ?? _invoice.currency,
                  ),
                  semanticLabel:
                      'Sisa tagihan ${_money(_invoice.outstandingAmount, _invoice.partyCurrency ?? _invoice.currency)}',
                  tone: !_invoice.isPaid
                      ? AppBalanceCardTone.brand
                      : AppBalanceCardTone.success,
                  footer: _BillingProgressFooter(invoice: _invoice),
                ),
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SizedBox(
                  height: 38,
                  child: TabBar(
                    controller: _tabs,
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                    indicator: BoxDecoration(
                      color: AppColors.primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.primaryColor,
                    labelStyle: _style(9.5, FontWeight.w700, Colors.white),
                    unselectedLabelStyle: _style(
                      9.5,
                      FontWeight.w600,
                      AppColors.primaryColor,
                    ),
                    tabs: const [
                      Tab(text: 'Ringkasan'),
                      Tab(text: 'Item'),
                      Tab(text: 'Pembayaran'),
                      Tab(text: 'Dokumen'),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    for (final tab in [
                      _summaryTab(),
                      _itemsTab(),
                      _paymentsTab(),
                      _documentsTab(),
                    ])
                      AppRefresh(onRefresh: _refresh, child: tab),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryTab() {
    final days = _invoice.daysUntilDue(DateTime.now());
    final settled = _invoice.isPaid;
    final overdue = days != null && days < 0;
    final dueLabel = !_invoice.normal
        ? _invoice.statusLabel
        : settled
        ? 'Tagihan sudah lunas'
        : _invoice.outstandingAmount == 0
        ? 'Tidak ada sisa tagihan'
        : days == null
        ? 'Tanggal jatuh tempo belum tersedia'
        : days < 0
        ? 'Lewat jatuh tempo ${days.abs()} hari'
        : days == 0
        ? 'Jatuh tempo hari ini'
        : 'Jatuh tempo dalam $days hari';
    final branch = _invoice.branchCity.isEmpty
        ? widget.invoice.branchName
        : _invoice.branchCity;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
      children: [
        _StatusBanner(overdue: overdue, settled: settled, label: dueLabel),
        const SizedBox(height: 14),
        _Section(
          title: 'Informasi Tagihan',
          children: [
            _InfoRow(label: 'Nomor Invoice', value: _invoice.invoiceNumber),
            _InfoRow(
              label: 'Tanggal Invoice',
              value: _date(_invoice.postingDate),
            ),
            _InfoRow(label: 'Jatuh Tempo', value: _date(_invoice.dueDate)),
            _InfoRow(label: 'Termin', value: _invoice.paymentTerm ?? '-'),
            _InfoRow(label: 'Status', value: _invoice.statusLabel),
            _InfoRow(
              label: 'Cabang',
              value: branch.isEmpty ? '-' : branch,
              last: true,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Ringkasan Nilai',
          children: [
            _InfoRow(label: 'Subtotal', value: _amount(_invoice.subtotal)),
            _InfoRow(label: 'Diskon', value: _amount(_invoice.discountAmount)),
            _InfoRow(label: 'Pajak', value: _amount(_invoice.taxAmount)),
            _InfoRow(
              label: 'Total Invoice',
              value: _amount(_invoice.grandTotal),
              emphasized: true,
            ),
            if (_invoice.obligation != _invoice.grandTotal) ...[
              _InfoRow(
                label: 'Pembulatan',
                value: _amount(_invoice.roundingAdjustment),
              ),
              _InfoRow(
                label: 'Setelah Pembulatan',
                value: _amount(_invoice.obligation),
              ),
            ],
            _InfoRow(
              label: 'Alokasi Payment Entry',
              value: switch (_paymentTotal) {
                final total? => _paymentAmount(total),
                null => '-',
              },
            ),
            const _InfoRow(label: 'Nota Kredit', value: '-'),
            _InfoRow(
              label: 'Sisa Tagihan',
              value: _money(
                _invoice.outstandingAmount,
                _invoice.partyCurrency ?? _invoice.currency,
              ),
              emphasized: true,
              last: true,
            ),
          ],
        ),
      ],
    );
  }

  String _amount(double? value) =>
      value == null ? '-' : _money(value, _invoice.currency);
  String _decimal(double value) =>
      NumberFormat('#,##0.######', 'id_ID').format(value);

  Widget _list(List<Widget> children) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
    itemCount: children.length,
    separatorBuilder: (_, _) => const SizedBox(height: 12),
    itemBuilder: (_, i) => children[i],
  );

  Widget _itemsTab() => _list([
    if (_invoice.items.isEmpty)
      const _EmptyTab(
        icon: Icons.inventory_2_outlined,
        message: 'Rincian barang tidak tersedia.',
      ),
    for (final item in _invoice.items)
      Container(
        decoration: AppCardStyles.compact,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.primaryColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name ?? item.description,
                    style: _style(12, FontWeight.w700),
                  ),
                  Text(item.code ?? '-', style: _style(10, FontWeight.w500)),
                  const SizedBox(height: 8),
                  Text(
                    '${_decimal(item.qty)} ${item.uom} \u00d7 ${_amount(item.rate)}',
                    style: _style(11, FontWeight.w500),
                  ),
                  if ((item.discountPercentage ?? 0) != 0)
                    Text(
                      'Diskon ${_decimal(item.discountPercentage!)}%',
                      style: _style(10, FontWeight.w500),
                    )
                  else if ((item.discountAmount ?? 0) != 0)
                    Text(
                      'Diskon per unit ${_amount(item.discountAmount)}',
                      style: _style(10, FontWeight.w500),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      _amount(item.amount),
                      style: _style(
                        12,
                        FontWeight.w700,
                        AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    _Section(
      title: '${_invoice.items.length} Item',
      children: [
        _InfoRow(label: 'Subtotal', value: _amount(_invoice.subtotal)),
        _InfoRow(
          label: 'Total Invoice',
          value: _amount(_invoice.grandTotal),
          emphasized: true,
          last: true,
        ),
      ],
    ),
  ]);

  Widget _paymentsTab() => _list([
    if (_invoice.schedule.isEmpty)
      const _EmptyTab(
        icon: Icons.schedule_outlined,
        message: 'Jadwal pembayaran tidak tersedia.',
      ),
    for (final term in _invoice.schedule)
      _Section(
        title: 'Jadwal Pembayaran',
        children: [
          _InfoRow(label: 'Termin', value: term.description),
          _InfoRow(label: 'Jatuh Tempo', value: _date(term.dueDate)),
          if (term.portion != null)
            _InfoRow(label: 'Porsi', value: '${_decimal(term.portion!)}%'),
          _InfoRow(label: 'Nominal', value: _amount(term.amount)),
          _InfoRow(
            label: 'Sisa Termin',
            value: _amount(term.outstanding),
            emphasized: true,
            last: true,
          ),
        ],
      ),
    ..._paymentSections(documents: false),
  ]);

  String _paymentAmount(double value) {
    final currency = _invoice.partyCurrency ?? _invoice.currency;
    if (currency == 'IDR' && value % 1 != 0) {
      return NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 2,
      ).format(value);
    }
    return _money(value, currency);
  }

  List<Widget> _paymentSections({required bool documents}) {
    final entries = _history?.entries ?? const <BillingPaymentEntry>[];
    return [
      _Section(
        title: documents
            ? 'Dokumen Pembayaran'
            : 'Riwayat Penyelesaian Tagihan',
        children: [
          if (_loadingPayments)
            const Padding(
              padding: EdgeInsets.all(12),
              child: AppShimmer(
                label: 'Memuat pembayaran',
                heights: [18, 18, 18],
              ),
            ),
          if (_paymentError != null) ...[
            Text(_paymentError!, style: _style(11, FontWeight.w500)),
            if (entries.isNotEmpty && _history!.complete)
              Text(
                'Menampilkan data terakhir.',
                style: _style(11, FontWeight.w500),
              ),
            TextButton(
              onPressed: _loadPayments,
              child: const Text('Coba Lagi'),
            ),
          ] else if (!_loadingPayments && _history != null && entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Tidak ada Payment Entry Receive terkait.',
                style: _style(11, FontWeight.w500),
              ),
            ),
          if (documents)
            for (final entry in entries)
              _InfoRow(
                label: 'Payment Entry',
                value: entry.name,
                last: entry == entries.last,
              )
          else if (_paymentTotal case final total? when entries.isNotEmpty)
            _InfoRow(
              label: 'Alokasi Payment Entry',
              value: _paymentAmount(total),
              emphasized: true,
              last: true,
            ),
        ],
      ),
      if (!documents)
        for (final entry in entries)
          _Section(
            title: entry.name,
            children: [
              _InfoRow(label: 'Tanggal', value: _date(entry.postingDate)),
              _InfoRow(label: 'Metode', value: entry.method ?? '-'),
              if (entry.referenceNo != null)
                _InfoRow(label: 'Referensi', value: entry.referenceNo!),
              if (entry.referenceDate != null)
                _InfoRow(
                  label: 'Tanggal Referensi',
                  value: _date(entry.referenceDate),
                ),
              const _InfoRow(label: 'Status', value: 'Tercatat'),
              _InfoRow(
                label: 'Alokasi Payment Entry',
                value: _paymentAmount(entry.amount),
                emphasized: true,
                last: true,
              ),
            ],
          ),
    ];
  }

  Widget _link(String name, VoidCallback action) => TextButton(
    onPressed: _loading || _orderSession != null || !_current ? null : action,
    child: Row(
      children: [
        Expanded(
          child: Text(
            name,
            style: _style(11, FontWeight.w600, AppColors.primaryColor),
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.primaryColor),
      ],
    ),
  );

  Widget _documentsTab() => _list([
    if (_orderSession != null)
      const AppShimmer(label: 'Memuat pesanan', heights: [54]),
    if (_invoice.orders.isNotEmpty)
      _Section(
        title: 'Pesanan Terkait',
        children: [
          for (final name in _invoice.orders)
            _link(name, () => _openOrder(name)),
        ],
      ),
    if (_invoice.deliveries.isNotEmpty)
      _Section(
        title: 'Pengiriman Terkait',
        children: [
          for (final name in _invoice.deliveries)
            _link(name, () => _openDelivery(name)),
        ],
      ),
    if (_invoice.purchaseOrderNumber != null ||
        _invoice.purchaseOrderDate != null)
      _Section(
        title: 'PO Customer',
        children: [
          _InfoRow(
            label: 'Nomor PO',
            value: _invoice.purchaseOrderNumber ?? '-',
          ),
          _InfoRow(
            label: 'Tanggal PO',
            value: _date(_invoice.purchaseOrderDate),
            last: true,
          ),
        ],
      ),
    if (_invoice.returnAgainst case final name? when name != _name)
      _Section(
        title: 'Invoice Asal',
        children: [_link(name, () => _openReturn(name))],
      ),
    ..._paymentSections(documents: true),
  ]);
}

class _InvoiceOverviewCard extends StatelessWidget {
  const _InvoiceOverviewCard({required this.invoice});

  final BillingInvoiceDetail invoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppCardStyles.major.copyWith(
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 10, 9),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE9ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    size: 21,
                    color: AppColors.primaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice.invoiceNumber,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _style(15, FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invoice.companyName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _style(10, FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 8),
                          BillingInvoiceStatusBadge(
                            status: invoice.status,
                            detailed: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: _OverviewDate(
                    label: 'Tanggal Invoice',
                    value: _date(invoice.postingDate),
                  ),
                ),
                Expanded(
                  child: _OverviewDate(
                    label: 'Jatuh Tempo',
                    value: _date(invoice.dueDate),
                    alignEnd: true,
                    emphasized: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewDate extends StatelessWidget {
  const _OverviewDate({
    required this.label,
    required this.value,
    this.alignEnd = false,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool alignEnd;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: alignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
        style: _style(10, FontWeight.w500, const Color(0xFF475569)),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
        style: _style(
          11,
          FontWeight.w700,
          emphasized ? AppColors.primaryColor : const Color(0xFF0F172A),
        ),
      ),
    ],
  );
}

class _BillingProgressFooter extends StatelessWidget {
  const _BillingProgressFooter({required this.invoice});

  final BillingInvoiceDetail invoice;

  @override
  Widget build(BuildContext context) {
    final settled = invoice.isPaid;
    final foreground = settled ? const Color(0xFF0A5A24) : Colors.white;
    final remainingRatio = invoice.remainingRatio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Tagihan: ${_money(invoice.grandTotal, invoice.currency)}',
          style: _style(10.5, FontWeight.w600, foreground),
        ),
        if (remainingRatio case final ratio?) ...[
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 7,
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Container(
                      color: settled
                          ? const Color(0xFFB9E7C7)
                          : const Color(0xCCFFFFFF),
                    ),
                    if (ratio < 1)
                      Container(
                        width: constraints.maxWidth * (1 - ratio),
                        color: settled
                            ? const Color(0xFF0C5D24)
                            : const Color(0xFF18B981),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sisa ${(ratio * 100).round()}%',
            style: _style(10.5, FontWeight.w700, foreground),
          ),
        ],
      ],
    );
  }
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: AppCardStyles.compact,
    child: Column(
      children: [
        Icon(icon, size: 34, color: const Color(0xFF94A3B8)),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: _style(11, FontWeight.w500, const Color(0xFF475569)),
        ),
      ],
    ),
  );
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.overdue,
    required this.settled,
    required this.label,
  });
  final bool overdue;
  final bool settled;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: settled
          ? const Color(0xFFEAF8EE)
          : overdue
          ? const Color(0xFFFFF1F2)
          : const Color(0xFFFFF7ED),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: settled
            ? const Color(0xFFB9E5C5)
            : overdue
            ? const Color(0xFFFECACA)
            : const Color(0xFFFED7AA),
      ),
    ),
    child: Row(
      children: [
        Icon(
          settled
              ? Icons.check_circle_rounded
              : overdue
              ? Icons.warning_amber_rounded
              : Icons.schedule_rounded,
          size: 18,
          color: settled
              ? const Color(0xFF16803C)
              : overdue
              ? AppColors.primaryColor
              : const Color(0xFFEA580C),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: _style(
              10.5,
              FontWeight.w700,
              settled
                  ? const Color(0xFF16803C)
                  : overdue
                  ? AppColors.primaryColor
                  : const Color(0xFFC2410C),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppCardStyles.major,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
          child: Text(title, style: _style(13, FontWeight.w700)),
        ),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
          child: Column(children: children),
        ),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.last = false,
  });
  final String label;
  final String value;
  final bool emphasized;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 11),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: _style(10, FontWeight.w400, const Color(0xFF475569)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 7,
          child: Text(
            value.isEmpty ? '-' : value,
            textAlign: TextAlign.end,
            softWrap: true,
            style: _style(
              11.5,
              emphasized ? FontWeight.w700 : FontWeight.w600,
              emphasized ? AppColors.primaryColor : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    ),
  );
}

TextStyle _style(
  double size,
  FontWeight weight, [
  Color color = const Color(0xFF1E293B),
]) => TextStyle(
  fontFamily: AppFonts.primaryFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
);

String _money(double value, String currency) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
  name: currency,
  decimalDigits: currency == 'IDR' ? 0 : null,
).format(value);

String _date(DateTime? value) =>
    value == null ? '-' : DateFormat('dd MMM yyyy', 'id_ID').format(value);
