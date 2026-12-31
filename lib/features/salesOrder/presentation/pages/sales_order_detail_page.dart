import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'dart:async';

import 'package:ekaplus_ekatunggal/features/billing/presentation/widgets/billing_invoice_list_card.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_erp_document.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_erp_session.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_detail_service.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_detail_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_item_detail_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'sales_order_document_detail_page.dart';
import 'sales_order_item_detail_page.dart';

class SalesOrderDetailPage extends StatefulWidget {
  const SalesOrderDetailPage({
    super.key,
    required this.salesOrder,
    this.reload,
    this.reloadOnOpen = false,
    this.erpSession,
    this.baseUrl = '',
    this.token = '',
  });
  final Future<Map<String, dynamic>> Function()? reload;
  final bool reloadOnOpen;
  final SalesOrderErpSession? erpSession;
  final Map<String, dynamic> salesOrder;
  final String baseUrl, token;
  @override
  State<SalesOrderDetailPage> createState() => _SalesOrderDetailPageState();
}

class _SalesOrderDetailPageState extends State<SalesOrderDetailPage>
    with SingleTickerProviderStateMixin {
  static const _sectionDivider = Divider(height: 1, color: Color(0xFFF3D9DB));
  static const _progressColor = Color(0xFF911326);
  late final TabController _tabs;
  bool _onlyPending = false;
  bool _loadingDetail = false;
  bool _detailFailed = false;
  late Map<String, dynamic> _order = widget.salesOrder;
  final _documentRequests =
      <SalesOrderDocumentKind, Future<List<Map<String, dynamic>>>>{};
  final _documentRevisions = <SalesOrderDocumentKind, int>{};

  Future<Map<String, dynamic>> _fetchOrder() async {
    final name = _s('name');
    final customer = _s('customer');
    if (widget.baseUrl.isNotEmpty) {
      final result = await SalesOrderDetailService().fetchDetail(
        baseUrl: widget.baseUrl,
        token: widget.token,
        salesOrderName: name,
        expectedCustomer: customer,
      );
      return result.toDetailMap();
    }
    if (widget.reload != null) return widget.reload!();
    throw StateError('Sumber pesanan tidak tersedia');
  }

  Future<void> _refresh() async {
    if (_loadingDetail) return;
    setState(() {
      _loadingDetail = true;
      _detailFailed = false;
      widget.erpSession?.clear();
      _documentRequests.clear();
    });
    try {
      final updated = await _fetchOrder();
      if (mounted) setState(() => _order = updated);
    } catch (_) {
      if (mounted && widget.reloadOnOpen) {
        setState(() => _detailFailed = true);
      } else if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Pesanan gagal diperbarui.',
          type: AppSnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loadingDetail = false);
    }
  }

  Future<Map<String, dynamic>?> _reloadRow(
    String key,
    String field,
    Object? id,
  ) async {
    final updated = await _fetchOrder();
    if (mounted) setState(() => _order = updated);
    final rows = (updated[key] as List? ?? const []).whereType<Map>();
    final row = rows.singleWhere((row) => row[field] == id);
    return Map<String, dynamic>.from(row);
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _tabs.addListener(_loadSelectedDocuments);
    if (widget.reloadOnOpen) unawaited(_refresh());
  }

  @override
  void dispose() {
    _tabs.removeListener(_loadSelectedDocuments);
    _tabs.dispose();
    super.dispose();
  }

  void _loadSelectedDocuments() {
    final session = widget.erpSession;
    if (session == null || _tabs.index < 2) return;
    final kind = SalesOrderDocumentKind.values[_tabs.index - 2];
    if (_documentRevisions[kind] == session.revision(kind)) return;
    _loadDocuments(kind);
  }

  Future<void> _loadDocuments(
    SalesOrderDocumentKind kind, {
    bool refresh = false,
  }) async {
    final session = widget.erpSession!;
    if (refresh) session.invalidate(kind);
    final request = session.list(kind);
    setState(() {
      _documentRequests[kind] = request;
      _documentRevisions[kind] = session.revision(kind);
    });
    try {
      await request;
    } catch (_) {
      // The tab's FutureBuilder displays the error and retry action.
    }
  }

  String _s(String key) => _order[key]?.toString() ?? '-';
  double _n(String key) {
    final value = _order[key];
    return value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<Map<String, dynamic>> get _items =>
      (_order['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  @override
  Widget build(BuildContext context) => _guardErpScope(_content());

  Widget _guardErpScope(Widget child) {
    final session = widget.erpSession;
    if (session == null) return child;
    return StreamBuilder<void>(
      stream: session.closed,
      builder: (_, _) => session.isActive
          ? child
          : const CustomHeaderScaffold(
              title: 'Detail Sales Order',
              showBackButton: true,
              body: Center(child: Text('Perusahaan aktif sudah berubah.')),
            ),
    );
  }

  Widget _content() => CustomHeaderScaffold(
    title: 'Detail Sales Order',
    showBackButton: true,
    bodyPadding: EdgeInsets.zero,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
              child: _hero(),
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
                    Tab(text: 'Rincian Barang'),
                    Tab(text: 'Pengiriman'),
                    Tab(text: 'Invoice'),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  AppRefresh(onRefresh: _refresh, child: _summaryContent()),
                  AppRefresh(onRefresh: _refresh, child: _orderContent()),
                  if (widget.erpSession == null) ...[
                    AppRefresh(onRefresh: _refresh, child: _deliveries()),
                    AppRefresh(onRefresh: _refresh, child: _invoices()),
                  ] else ...[
                    _relatedDocuments(SalesOrderDocumentKind.deliveryNote),
                    _relatedDocuments(SalesOrderDocumentKind.invoice),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _hero() {
    final rawStatus = _s('status');
    final completed = rawStatus == 'Completed' || rawStatus == 'delivered';
    final paymentTerm = _s('paymentTermsTemplate');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALES ORDER',
                      style: _style(
                        9,
                        FontWeight.w700,
                        const Color(0xFF64748B),
                      ).copyWith(letterSpacing: .3),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _s('name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        15,
                        FontWeight.w700,
                        const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _badge(
                _status(rawStatus),
                success: completed,
                info: rawStatus == 'partially_delivered',
                icon: completed ? Icons.check_circle : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _sectionDivider,
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 12,
                color: _progressColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _date(_s('transactionDate')),
                  style: _style(11, FontWeight.w500, const Color(0xFF475569)),
                ),
              ),
              if (paymentTerm != '-')
                Expanded(
                  child: Text(
                    'Term $paymentTerm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: _style(11, FontWeight.w600, const Color(0xFF0F172A)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryContent() => _loadingDetail && widget.reloadOnOpen
      ? const AppPageLoading(label: 'Memuat ringkasan pesanan')
      : ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            if (_detailFailed)
              ListTile(
                title: const Text('Detail pesanan gagal dimuat.'),
                trailing: TextButton(
                  onPressed: _refresh,
                  child: const Text('Coba Lagi'),
                ),
              ),
            _orderInfoCard(),
            const SizedBox(height: 10),
            _summaryCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeading(Icons.bar_chart_rounded, 'Progress Pesanan'),
                  const SizedBox(height: 10),
                  _progress('Pengiriman', _n('perDelivered'), 'Terkirim'),
                  const SizedBox(height: 10),
                  _progress('Penagihan', _n('perBilled'), 'Ditagihkan'),
                ],
              ),
            ),
            if (_s('shippingAddress') != '-') ...[
              const SizedBox(height: 10),
              _addressCard('Alamat Pengiriman', _s('shippingAddress')),
            ] else if (_s('customerAddress') != '-' ||
                _s('addressDisplay') != '-') ...[
              const SizedBox(height: 10),
              _addressCard(
                'Alamat Customer',
                _s('customerAddress') != '-'
                    ? _s('customerAddress')
                    : _s('addressDisplay'),
              ),
            ],
            const SizedBox(height: 16),
          ],
        );

  Widget _orderInfoCard() {
    final rows = [
      ('Nama Customer', _s('customerName')),
      ('Tanggal Pesanan', _date(_s('transactionDate'))),
      ('Target Pengiriman', _date(_s('deliveryDate'))),
      ('Payment Term', _s('paymentTermsTemplate')),
    ];
    return _summaryCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        children: [
          _sectionHeading(Icons.description_outlined, 'Informasi Pesanan'),
          for (var index = 0; index < rows.length; index++) ...[
            if (index > 0) _sectionDivider,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      rows[index].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        10,
                        FontWeight.w400,
                        const Color(0xFF475569),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 7,
                    child: Text(
                      rows[index].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: _style(
                        11.5,
                        FontWeight.w600,
                        const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryCard({required EdgeInsets padding, required Widget child}) =>
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8B7BA)),
        ),
        child: child,
      );

  Widget _sectionHeading(IconData icon, String title) => Column(
    children: [
      Row(
        children: [
          Icon(icon, size: 17, color: _progressColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: _style(13, FontWeight.w700, const Color(0xFF0F172A)),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _sectionDivider,
    ],
  );

  Widget _addressCard(String title, String address) => _summaryCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(Icons.location_on_outlined, title),
        const SizedBox(height: 7),
        Text(
          address,
          style: _style(
            11,
            FontWeight.w400,
            const Color(0xFF475569),
          ).copyWith(height: 1.4),
        ),
      ],
    ),
  );

  Widget _orderContent() {
    if (widget.reloadOnOpen && _order['isErpDetail'] != true) {
      if (!_detailFailed) {
        return const AppPageLoading(label: 'Memuat rincian barang');
      }
      return RefreshViewport(
        child: ListTile(
          title: const Text('Rincian barang gagal dimuat.'),
          trailing: TextButton(
            onPressed: _refresh,
            child: const Text('Coba Lagi'),
          ),
        ),
      );
    }
    final items = _items;
    final pending = items
        .where((item) => _num(item['pendingDeliveryQty']) > 0)
        .toList();
    final shown = _onlyPending ? pending : items;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Pesanan Anda',
          style: _style(13, FontWeight.w700, const Color(0xFF1E293B)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _filter(
              'Semua (${items.length})',
              !_onlyPending,
              () => setState(() => _onlyPending = false),
            ),
            const SizedBox(width: 7),
            _filter(
              'Belum Terkirim (${pending.length})',
              _onlyPending,
              () => setState(() => _onlyPending = true),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (shown.isEmpty)
          _empty('Tidak ada produk pada filter ini.')
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryColor, width: .8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < shown.length; index++) ...[
                  _product(shown[index]),
                  if (index != shown.length - 1)
                    const Divider(
                      height: 1,
                      indent: 10,
                      endIndent: 10,
                      color: Color(0xFFE8A4A7),
                    ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF9E4E7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Pesanan',
                style: _style(11, FontWeight.w700, const Color(0xFF1E293B)),
              ),
              const SizedBox(height: 2),
              Text(
                _money(_n('grandTotal'), _s('currency')),
                style: _style(18, FontWeight.w700, AppColors.primaryColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _product(Map<String, dynamic> item) {
    final status = _itemDeliveryStatus(item);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openItem(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primaryColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['itemName']?.toString() ?? '-',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        11.5,
                        FontWeight.w700,
                        const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Jumlah: ${_formatQty(_num(item['qty']))} ${item['uom'] ?? '-'}',
                      style: _style(
                        8.5,
                        FontWeight.w500,
                        const Color(0xFF475569),
                      ),
                    ),
                    Text(
                      'Harga/unit: ${_money(_num(item['rate']), _s('currency'))}',
                      style: _style(
                        8.5,
                        FontWeight.w500,
                        const Color(0xFF475569),
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        text: 'Subtotal: ',
                        children: [
                          TextSpan(
                            text: _money(_num(item['amount']), _s('currency')),
                            style: const TextStyle(
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      style: _style(
                        8.5,
                        FontWeight.w500,
                        const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(maxWidth: 94),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: status.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  status.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: _style(8, FontWeight.w700, status.foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ({String label, Color foreground, Color background}) _itemDeliveryStatus(
    Map<String, dynamic> item,
  ) {
    final remaining = _num(item['remainingQty']);
    final delivered = _num(item['deliveredQty']);
    if (_order['isErpDetail'] == true) {
      final inactiveLabel = switch ((_order['docStatus'], _s('status'))) {
        (2, _) || (_, 'Cancelled') when remaining > 0 => 'Dibatalkan',
        (_, 'Closed') when remaining > 0 => 'Ditutup',
        (_, 'On Hold') when remaining > 0 => 'Ditunda',
        (0, _) || (_, 'Draft') when remaining > 0 => 'Draft',
        _ when _num(item['qty']) <= 0 => 'Status tidak tersedia',
        _ => null,
      };
      if (inactiveLabel != null) {
        return (
          label: inactiveLabel,
          foreground: const Color(0xFF475569),
          background: const Color(0xFFF1F5F9),
        );
      }
    }
    if (item['isOverdue'] == true && remaining > 0) {
      return (
        label: 'Terlambat',
        foreground: const Color(0xFFDC2626),
        background: const Color(0xFFFFF1F2),
      );
    }
    if (remaining <= 0) {
      return (
        label: 'Sudah terkirim',
        foreground: const Color(0xFF15803D),
        background: const Color(0xFFDCFCE7),
      );
    }
    if (delivered > 0) {
      return (
        label: 'Terkirim sebagian',
        foreground: const Color(0xFF2563EB),
        background: const Color(0xFFEFF6FF),
      );
    }
    return (
      label: 'Belum dikirim',
      foreground: const Color(0xFFB91C1C),
      background: const Color(0xFFFFE8CC),
    );
  }

  List<Map<String, dynamic>> _documents(String key) =>
      (_order[key] as List? ?? const [])
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList(growable: false);

  Widget _relatedDocuments(SalesOrderDocumentKind kind) {
    final isDelivery = kind == SalesOrderDocumentKind.deliveryNote;
    final label = isDelivery ? 'pengiriman' : 'invoice';
    return AppRefresh(
      onRefresh: () => _loadDocuments(kind, refresh: true),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _documentRequests[kind],
        builder: (_, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return AppPageLoading(label: 'Memuat $label');
          }
          if (snapshot.hasError) {
            return RefreshViewport(
              child: ListTile(
                title: Text('Data $label gagal dimuat.'),
                trailing: TextButton(
                  onPressed: () => _loadDocuments(kind, refresh: true),
                  child: const Text('Coba Lagi'),
                ),
              ),
            );
          }
          final rows = snapshot.requireData;
          if (rows.isEmpty) {
            return RefreshViewport(
              child: _documentEmpty(
                icon: isDelivery
                    ? Icons.local_shipping_outlined
                    : Icons.receipt_long_outlined,
                title: 'Belum ada $label terkait',
                message: '',
              ),
            );
          }
          final items = _items;
          final fulfilled = items
              .where(
                (item) =>
                    _num(item['qty']) > 0 && _num(item['remainingQty']) == 0,
              )
              .length;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            children: [
              _surface(
                child: Row(
                  children: [
                    _metric(
                      '${rows.length}',
                      isDelivery ? 'Dokumen' : 'Invoice',
                    ),
                    if (isDelivery && _order['isErpDetail'] == true)
                      _metric('$fulfilled/${items.length}', 'Barang Terpenuhi'),
                    if (_order['isErpDetail'] == true)
                      _metric(
                        '${_n(isDelivery ? 'perDelivered' : 'perBilled').toStringAsFixed(0)}%',
                        isDelivery ? 'Terkirim' : 'Ditagihkan',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ...rows.map(isDelivery ? _deliveryCard : _invoiceCard),
            ],
          );
        },
      ),
    );
  }

  Widget _deliveries() {
    final rows = _documents('deliveryNotes');
    if (rows.isEmpty) {
      return RefreshViewport(
        child: _documentEmpty(
          icon: Icons.local_shipping_outlined,
          title: widget.reloadOnOpen
              ? 'Data pengiriman belum tersedia'
              : 'Belum ada pengiriman',
          message: widget.reloadOnOpen
              ? ''
              : 'Informasi jadwal dan dokumen pengiriman akan tampil setelah pesanan diproses untuk dikirim.',
        ),
      );
    }
    final totalQty = rows.fold<double>(
      0,
      (value, row) => value + _num(row['totalQty']),
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      children: [
        _surface(
          child: Row(
            children: [
              _metric('${rows.length}', 'Dokumen'),
              _metric(_formatQty(totalQty), 'Total Dikirim'),
              _metric('${_items.length}', 'Produk SO'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...rows.map(_deliveryCard),
      ],
    );
  }

  Widget _deliveryCard(Map<String, dynamic> row) {
    final status = row['status']?.toString() ?? '-';
    final session = row['erpDocument'] == true ? widget.erpSession : null;
    final name = row['document']?.toString() ?? '-';
    final delivered =
        session == null && status.toLowerCase().contains('deliver');
    return _surface(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _guardErpScope(
            SalesOrderDeliveryNoteDetailPage(
              document: row,
              load: session == null
                  ? null
                  : () => session.document(
                      SalesOrderDocumentKind.deliveryNote,
                      name,
                    ),
              reload: session == null
                  ? () =>
                        _reloadRow('deliveryNotes', 'document', row['document'])
                  : () => session.document(
                      SalesOrderDocumentKind.deliveryNote,
                      name,
                      refresh: true,
                    ),
            ),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.local_shipping_outlined,
              color: AppColors.primaryColor,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row['document']?.toString() ?? '-',
                  style: _style(11.5, FontWeight.w700, const Color(0xFF1E293B)),
                ),
                const SizedBox(height: 3),
                Text(
                  _date(row['postingDate']?.toString() ?? '-'),
                  style: _style(9.5, FontWeight.w400, const Color(0xFF64748B)),
                ),
                if (session == null) ...[
                  const SizedBox(height: 3),
                  Text(
                    '${row['itemCount'] ?? 0} produk • ${_formatQty(_num(row['totalQty']))} item dikirim',
                    style: _style(9, FontWeight.w600, const Color(0xFF475569)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _badge(
                row['isReturn'] == true
                    ? 'Retur'
                    : delivered
                    ? 'Terkirim'
                    : status,
                success: delivered,
              ),
              const SizedBox(height: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.primaryColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _invoices() {
    final rows = _documents('salesInvoices');
    if (rows.isEmpty) {
      return RefreshViewport(
        child: _documentEmpty(
          icon: Icons.receipt_long_outlined,
          title: widget.reloadOnOpen
              ? 'Data invoice belum tersedia'
              : 'Belum ada invoice',
          message: widget.reloadOnOpen
              ? ''
              : 'Invoice, jatuh tempo, dan status pembayaran akan tampil setelah tagihan diterbitkan.',
        ),
      );
    }
    final total = rows.fold<double>(
      0,
      (value, row) => value + _num(row['grandTotal']),
    );
    final outstanding = rows.fold<double>(
      0,
      (value, row) => value + _num(row['outstandingAmount']),
    );
    final currency = rows.first['currency']?.toString() ?? 'IDR';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      children: [
        _surface(
          child: Column(
            children: [
              _row('Total Ditagihkan', _money(total, currency)),
              _row('Sisa Tagihan', _money(outstanding, currency), last: true),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...rows.map(_invoiceCard),
      ],
    );
  }

  Widget _invoiceCard(Map<String, dynamic> row) {
    final session = row['erpDocument'] == true ? widget.erpSession : null;
    final name = row['document']?.toString() ?? '-';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BillingInvoiceListCard(
        invoiceNumber: name,
        asOfDate: DateTime.now(),
        dueDate: DateTime.tryParse(row['dueDate']?.toString() ?? ''),
        status: row['isReturn'] == true
            ? 'Return'
            : row['status']?.toString() ?? '-',
        currency: row['currency']?.toString() ?? 'IDR',
        grandTotal: _num(row['grandTotal']),
        outstandingAmount: _num(row['outstandingAmount']),

        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _guardErpScope(
              SalesOrderInvoiceDetailPage(
                document: row,
                load: session == null
                    ? null
                    : () => session.document(
                        SalesOrderDocumentKind.invoice,
                        name,
                      ),
                reload: session == null
                    ? () => _reloadRow(
                        'salesInvoices',
                        'document',
                        row['document'],
                      )
                    : () => session.document(
                        SalesOrderDocumentKind.invoice,
                        name,
                        refresh: true,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _documentEmpty({
    required IconData icon,
    required String title,
    required String message,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: const Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: _style(13, FontWeight.w700, const Color(0xFF1E293B)),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _style(
                11,
                FontWeight.w400,
                const Color(0xFF64748B),
              ).copyWith(height: 1.4),
            ),
          ],
        ],
      ),
    ),
  );

  Future<void> _openItem(Map<String, dynamic> item) async {
    final rowId = item['rowId']?.toString() ?? '';
    final responseDetail = _itemDetail(item);
    if (rowId.isEmpty || rowId == '-') return;
    if (responseDetail == null && widget.baseUrl.isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _guardErpScope(
          SalesOrderItemDetailPage(
            baseUrl: widget.baseUrl,
            token: widget.token,
            salesOrder: _s('name'),
            salesOrderItem: rowId,
            initialData: responseDetail,
            loadHistory: widget.erpSession == null
                ? null
                : (kind, refresh) {
                    final session = widget.erpSession!;
                    if (refresh) session.invalidate(kind);
                    return session.history(kind, rowId);
                  },
            reload: widget.baseUrl.isNotEmpty
                ? null
                : () async {
                    final updated = await _reloadRow(
                      'items',
                      'rowId',
                      item['rowId'],
                    );
                    final detail = updated == null
                        ? null
                        : _itemDetail(updated);
                    if (detail == null) {
                      throw StateError('Barang tidak tersedia');
                    }
                    return detail;
                  },
          ),
        ),
      ),
    );
  }

  SalesOrderItemDetail? _itemDetail(Map<String, dynamic> item) {
    final erpItem = item['erpItem'];
    if (erpItem is SalesOrderDetailItem) {
      return SalesOrderItemDetail(
        salesOrder: _s('name'),
        item: erpItem,
        deliveryNotes: const [],
        salesInvoices: const [],
        deliveryHistoryScope: 'unavailable',
        invoiceHistoryScope: 'unavailable',
        deliveryHistoryNote: '-',
        invoiceHistoryNote: '-',
        deliveryStatusLabel: _itemDeliveryStatus(item).label,
      );
    }
    final raw = item['responseDetail'];
    return raw is Map
        ? SalesOrderItemDetail.fromJson(Map<String, dynamic>.from(raw))
        : null;
  }

  Widget _surface({
    required Widget child,
    EdgeInsets margin = EdgeInsets.zero,
    VoidCallback? onTap,
  }) => Container(
    margin: margin,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFF1F5F9)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D0F172A),
          blurRadius: 9,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    ),
  );
  Widget _progress(String label, double value, String caption) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: label,
                children: [
                  TextSpan(
                    text: ' • $caption',
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
              style: _style(10.5, FontWeight.w600, const Color(0xFF1E293B)),
            ),
          ),
          Text(
            '${value.toStringAsFixed(0)}%',
            style: _style(10.5, FontWeight.w700, _progressColor),
          ),
        ],
      ),
      const SizedBox(height: 5),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: value.clamp(0, 100) / 100,
          minHeight: 6,
          color: _progressColor,
          backgroundColor: const Color(0xFFF1F5F9),
        ),
      ),
    ],
  );
  Widget _row(String label, String value, {bool last = false}) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: _style(10, FontWeight.w400, const Color(0xFF475569)),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: _style(11.5, FontWeight.w600, const Color(0xFF1E293B)),
          ),
        ),
      ],
    ),
  );
  Widget _metric(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: _style(15, FontWeight.w700, AppColors.primaryColor)),
        Text(
          label,
          textAlign: TextAlign.center,
          style: _style(9, FontWeight.w400, const Color(0xFF64748B)),
        ),
      ],
    ),
  );
  Widget _filter(String label, bool selected, VoidCallback tap) => InkWell(
    onTap: tap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryColor : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? AppColors.primaryColor : const Color(0xFFE2E8F0),
        ),
      ),
      child: Text(
        label,
        style: _style(
          10.5,
          FontWeight.w700,
          selected ? Colors.white : const Color(0xFF334155),
        ),
      ),
    ),
  );
  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.all(30),
    child: Center(
      child: Text(
        text,
        style: _style(11, FontWeight.w500, const Color(0xFF64748B)),
      ),
    ),
  );
}

Widget _badge(
  String label, {
  bool danger = false,
  bool success = false,
  bool info = false,
  IconData? icon,
}) {
  final color = danger
      ? const Color(0xFFDC2626)
      : success
      ? const Color(0xFF059669)
      : info
      ? const Color(0xFF2563EB)
      : const Color(0xFFD97706);
  final text = Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: _style(9.5, FontWeight.w700, color),
  );
  return Container(
    constraints: const BoxConstraints(maxWidth: 145),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(.09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: icon == null
        ? text
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11, color: color),
              const SizedBox(width: 4),
              Flexible(child: text),
            ],
          ),
  );
}

TextStyle _style(double size, FontWeight weight, Color color) => TextStyle(
  fontFamily: AppFonts.primaryFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
);
double _num(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _status(String value) => switch (value) {
  'partially_delivered' => 'Terkirim Sebagian',
  'not_delivered' => 'Belum Terkirim',
  'delivered' => 'Sudah Terkirim',
  'To Deliver' => 'Menunggu Pengiriman',
  'To Bill' => 'Menunggu Tagihan',
  'To Deliver and Bill' => 'Pengiriman & Tagihan',
  'Completed' => 'Selesai',
  _ => value,
};
String _date(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : DateFormat('d MMM yyyy', 'id_ID').format(date);
}

String _money(double value, String currency) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: currency == 'IDR' ? 'Rp' : '$currency ',
  decimalDigits: currency == 'IDR' ? 0 : 2,
).format(value);
String _formatQty(double value) =>
    NumberFormat('#,##0.#########', 'id_ID').format(value);
