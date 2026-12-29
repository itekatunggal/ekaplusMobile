import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_detail_service.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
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
    this.baseUrl = '',
    this.token = '',
  });
  final Future<Map<String, dynamic>> Function()? reload;
  final Map<String, dynamic> salesOrder;
  final String baseUrl, token;
  @override
  State<SalesOrderDetailPage> createState() => _SalesOrderDetailPageState();
}

class _SalesOrderDetailPageState extends State<SalesOrderDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _onlyPending = false;
  late Map<String, dynamic> _order = widget.salesOrder;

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
    try {
      final updated = await _fetchOrder();
      if (mounted) setState(() => _order = updated);
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Pesanan gagal diperbarui.',
          type: AppSnackbarType.error,
        );
      }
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
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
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
  Widget build(BuildContext context) => CustomHeaderScaffold(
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
            if (_order['summaryOnly'] == true)
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: _summaryContent(),
                ),
              )
            else ...[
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
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _summaryContent(),
                    ),
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _orderContent(),
                    ),
                    RefreshIndicator(onRefresh: _refresh, child: _deliveries()),
                    RefreshIndicator(onRefresh: _refresh, child: _invoices()),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _hero() {
    final rawStatus = _s('status');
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
          Text(
            'SALES ORDER',
            style: _style(
              9,
              FontWeight.w700,
              const Color(0xFF64748B),
            ).copyWith(letterSpacing: .3),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  _s('name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(16, FontWeight.w700, const Color(0xFF0F172A)),
                ),
              ),
              const SizedBox(width: 8),
              _badge(
                _status(rawStatus),
                success: rawStatus == 'Completed' || rawStatus == 'delivered',
                info: rawStatus == 'partially_delivered',
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            _date(_s('transactionDate')),
            style: _style(10, FontWeight.w500, const Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _summaryContent() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(12),
    children: [
      Text(
        'Informasi Pesanan',
        style: _style(12, FontWeight.w700, const Color(0xFF1E293B)),
      ),
      const SizedBox(height: 8),
      _surface(
        child: Column(
          children: [
            _row('Nama PT', _s('customerName')),
            _row('Tanggal Pesanan', _date(_s('transactionDate'))),
            if (_order['summaryOnly'] == true) ...[
              _row('Cabang', _s('branch')),
              _row('BCID', _s('bcid')),
              _row(
                'Total Pesanan',
                _money(_n('grandTotal'), _s('currency')),
                last: true,
              ),
            ] else ...[
              _row('Target Pengiriman', _date(_s('deliveryDate'))),
              _row('Customer PO', _s('customerPoNo')),
              _row('Tanggal PO', _date(_s('customerPoDate'))),
              _row('Payment Term', _paymentTermLabel(), last: true),
            ],
          ],
        ),
      ),
      const SizedBox(height: 10),
      _surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress Pesanan',
              style: _style(11, FontWeight.w700, const Color(0xFF1E293B)),
            ),
            const SizedBox(height: 12),
            _progress('Pengiriman', _n('perDelivered'), 'Terkirim'),
            const SizedBox(height: 10),
            if (_order['summaryOnly'] != true)
              _progress('Penagihan', _n('perBilled'), 'Ditagihkan'),
          ],
        ),
      ),
      if (_order['summaryOnly'] == true)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(
            'Rincian barang, dokumen pengiriman, dan invoice belum tersedia.',
          ),
        ),
      if (_s('shippingAddress') != '-') ...[
        const SizedBox(height: 10),
        _addressCard('Alamat Pengiriman', _s('shippingAddress')),
      ],
      const SizedBox(height: 16),
    ],
  );

  String _paymentTermLabel() {
    final days = _n('paymentTermDays').toInt();
    return days > 0 ? '$days Hari' : '-';
  }

  Widget _addressCard(String title, String address) => _surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: _style(11, FontWeight.w700, const Color(0xFF1E293B)),
        ),
        const SizedBox(height: 7),
        Text(
          address,
          style: _style(
            10.5,
            FontWeight.w400,
            const Color(0xFF475569),
          ).copyWith(height: 1.4),
        ),
      ],
    ),
  );

  Widget _orderContent() {
    final summary = _order['itemSummary'] is Map
        ? Map<String, dynamic>.from(_order['itemSummary'])
        : <String, dynamic>{};
    final shown = _onlyPending
        ? _items.where((e) => _num(e['pendingDeliveryQty']) > 0).toList()
        : _items;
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
              'Semua (${summary['totalRows'] ?? _items.length})',
              !_onlyPending,
              () => setState(() => _onlyPending = false),
            ),
            const SizedBox(width: 7),
            _filter(
              'Belum Terkirim (${summary['remainingRows'] ?? 0})',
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

  Widget _deliveries() {
    final rows = _documents('deliveryNotes');
    if (rows.isEmpty) {
      return RefreshViewport(
        child: _documentEmpty(
          icon: Icons.local_shipping_outlined,
          title: 'Belum ada pengiriman',
          message:
              'Informasi jadwal dan dokumen pengiriman akan tampil setelah pesanan diproses untuk dikirim.',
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
    final delivered = status.toLowerCase().contains('deliver');
    return _surface(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SalesOrderDeliveryNoteDetailPage(
            document: row,
            reload: () =>
                _reloadRow('deliveryNotes', 'document', row['document']),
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
                const SizedBox(height: 3),
                Text(
                  '${row['itemCount'] ?? 0} produk • ${_formatQty(_num(row['totalQty']))} item dikirim',
                  style: _style(9, FontWeight.w600, const Color(0xFF475569)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _badge(delivered ? 'Terkirim' : status, success: delivered),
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
          title: 'Belum ada invoice',
          message:
              'Invoice, jatuh tempo, dan status pembayaran akan tampil setelah tagihan diterbitkan.',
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
    final status = row['status']?.toString() ?? '-';
    final paid = status.toLowerCase().contains('paid');
    final currency = row['currency']?.toString() ?? 'IDR';
    return _surface(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SalesOrderInvoiceDetailPage(
            document: row,
            reload: () =>
                _reloadRow('salesInvoices', 'document', row['document']),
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
              Icons.receipt_long_outlined,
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
                  'Jatuh tempo ${_date(row['dueDate']?.toString() ?? '-')}',
                  style: _style(9.5, FontWeight.w400, const Color(0xFF64748B)),
                ),
                const SizedBox(height: 3),
                Text(
                  _money(_num(row['grandTotal']), currency),
                  style: _style(10, FontWeight.w700, AppColors.primaryColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _badge(paid ? 'Lunas' : status, success: paid),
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
      ),
    ),
  );

  Future<void> _openItem(Map<String, dynamic> item) async {
    final rowId = item['rowId']?.toString() ?? '';
    final rawResponseDetail = item['responseDetail'];
    final responseDetail = rawResponseDetail is Map
        ? SalesOrderItemDetail.fromJson(
            Map<String, dynamic>.from(rawResponseDetail),
          )
        : null;
    if (rowId.isEmpty || rowId == '-') return;
    if (responseDetail == null && widget.baseUrl.isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalesOrderItemDetailPage(
          baseUrl: widget.baseUrl,
          token: widget.token,
          salesOrder: _s('name'),
          salesOrderItem: rowId,
          initialData: responseDetail,
          reload: widget.baseUrl.isNotEmpty
              ? null
              : () async {
                  final updated = await _reloadRow(
                    'items',
                    'rowId',
                    item['rowId'],
                  );
                  return SalesOrderItemDetail.fromJson(
                    Map<String, dynamic>.from(
                      updated!['responseDetail'] as Map,
                    ),
                  );
                },
        ),
      ),
    );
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
            child: Text(
              label,
              style: _style(10, FontWeight.w500, const Color(0xFF475569)),
            ),
          ),
          Text(
            '${value.toStringAsFixed(0)}%',
            style: _style(10, FontWeight.w700, const Color(0xFF1E293B)),
          ),
        ],
      ),
      const SizedBox(height: 5),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: value.clamp(0, 100) / 100,
          minHeight: 6,
          color: AppColors.primaryColor,
          backgroundColor: const Color(0xFFF1F5F9),
        ),
      ),
      const SizedBox(height: 4),
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          caption,
          style: _style(9, FontWeight.w400, const Color(0xFF94A3B8)),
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
            style: _style(10, FontWeight.w400, const Color(0xFF64748B)),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: _style(10.5, FontWeight.w600, const Color(0xFF1E293B)),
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
}) {
  final color = danger
      ? const Color(0xFFDC2626)
      : success
      ? const Color(0xFF059669)
      : info
      ? const Color(0xFF2563EB)
      : const Color(0xFFD97706);
  return Container(
    constraints: const BoxConstraints(maxWidth: 145),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(.09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _style(8.5, FontWeight.w700, color),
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
    NumberFormat('#,##0.###', 'id_ID').format(value);
