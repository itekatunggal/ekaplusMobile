import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/features/billing/presentation/widgets/billing_invoice_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SalesOrderDeliveryNoteDetailPage extends StatelessWidget {
  const SalesOrderDeliveryNoteDetailPage({
    super.key,
    required this.document,
    this.reload,
    this.load,
  });

  final Future<Map<String, dynamic>?> Function()? reload;
  final Future<Map<String, dynamic>> Function()? load;
  final Map<String, dynamic> document;

  @override
  Widget build(BuildContext context) => _DocumentDetailPage(
    title: 'Detail Pengiriman',
    document: document,
    reload: reload,
    load: load,
    type: _DocumentType.deliveryNote,
  );
}

class SalesOrderInvoiceDetailPage extends StatelessWidget {
  const SalesOrderInvoiceDetailPage({
    super.key,
    required this.document,
    this.reload,
    this.load,
  });

  final Future<Map<String, dynamic>?> Function()? reload;
  final Future<Map<String, dynamic>> Function()? load;
  final Map<String, dynamic> document;

  @override
  Widget build(BuildContext context) => _DocumentDetailPage(
    title: 'Detail Invoice',
    document: document,
    reload: reload,
    load: load,
    type: _DocumentType.invoice,
  );
}

enum _DocumentType { deliveryNote, invoice }

class _DocumentDetailPage extends StatefulWidget {
  const _DocumentDetailPage({
    required this.title,
    required this.document,
    required this.type,
    required this.reload,
    required this.load,
  });

  final String title;
  final Future<Map<String, dynamic>?> Function()? reload;
  final Future<Map<String, dynamic>> Function()? load;
  final Map<String, dynamic> document;
  final _DocumentType type;

  @override
  State<_DocumentDetailPage> createState() => _DocumentDetailPageState();
}

class _DocumentDetailPageState extends State<_DocumentDetailPage> {
  late Map<String, dynamic> document = widget.document;
  Future<Map<String, dynamic>>? _initialLoad;
  String get title => widget.title;
  _DocumentType get type => widget.type;

  @override
  void initState() {
    super.initState();
    _initialLoad = widget.load?.call();
  }

  Future<void> _refresh() async {
    try {
      final next = await widget.reload!();
      if (next == null) throw StateError('Dokumen tidak tersedia');
      if (mounted) {
        setState(() {
          document = next;
          if (widget.load != null) _initialLoad = Future.value(next);
        });
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Dokumen gagal diperbarui.',
          type: AppSnackbarType.error,
        );
      }
    }
  }

  bool get _isDelivery => type == _DocumentType.deliveryNote;
  bool get _isErp => document['erpDocument'] == true;
  String _s(String key) => document[key]?.toString().trim().isNotEmpty == true
      ? document[key].toString()
      : '-';
  double _n(String key) {
    final value = document[key];
    return value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<Map<String, dynamic>> get _items =>
      (document['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);

  @override
  Widget build(BuildContext context) => CustomHeaderScaffold(
    title: title,
    showBackButton: true,
    bodyPadding: EdgeInsets.zero,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _initialLoad,
          builder: (_, snapshot) {
            if (widget.load != null) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const AppPageLoading(label: 'Memuat dokumen');
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Detail dokumen gagal dimuat.'),
                      TextButton(
                        onPressed: () {
                          final request = widget.load!();
                          setState(() {
                            _initialLoad = request;
                          });
                        },
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                );
              }
              // Refresh replaces the completed snapshot with the updated document.
              document = snapshot.requireData;
            }
            final content = ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              children: [
                _documentHeader(),
                const SizedBox(height: 12),
                if (_isDelivery)
                  _deliveryInformation()
                else
                  _invoiceInformation(),
                if ((_isDelivery && _hasValue(document['destination'])) ||
                    (_isErp && _hasValue(document['customerAddress']))) ...[
                  const SizedBox(height: 12),
                  _addressSection(),
                ],
                if (_items.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _itemsSection(),
                ] else if (_isErp && document['fullDelivery'] != true) ...[
                  const SizedBox(height: 12),
                  _section(
                    title: 'Barang Sales Order',
                    child: const Text(
                      'Baris untuk pesanan ini belum terhubung.',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            );
            return widget.reload == null
                ? content
                : AppRefresh(onRefresh: _refresh, child: content);
          },
        ),
      ),
    ),
  );

  Widget _documentHeader() {
    final isReturn = document['isReturn'] == true;
    final status = _s('status');
    return _surface(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              _isDelivery
                  ? Icons.local_shipping_outlined
                  : Icons.receipt_long_outlined,
              color: AppColors.primaryColor,
              size: 23,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isDelivery ? 'DELIVERY NOTE' : 'SALES INVOICE',
                  style: _style(
                    8.5,
                    FontWeight.w700,
                    const Color(0xFF64748B),
                  ).copyWith(letterSpacing: .35),
                ),
                const SizedBox(height: 2),
                Text(
                  _s('document'),
                  style: _style(14, FontWeight.w700, const Color(0xFF1E293B)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (_isDelivery)
            _statusBadge(isReturn ? 'Retur' : status)
          else
            BillingInvoiceStatusBadge(
              status: isReturn ? 'Return' : status,
              detailed: true,
            ),
        ],
      ),
    );
  }

  Widget _deliveryInformation() => _section(
    title: 'Informasi Pengiriman',
    child: Column(
      children: [
        _infoRow('Tanggal Dokumen', _date(_s('postingDate'))),
        if (!_isErp || _hasValue(document['scheduledDate']))
          _infoRow('Jadwal Kirim', _date(_s('scheduledDate'))),
        if (_isErp && _hasValue(document['postingTime']))
          _infoRow('Jam Dokumen', _s('postingTime')),
        if (_hasValue(document['returnAgainst']))
          _infoRow('Retur dari', _s('returnAgainst')),
        if (_hasValue(document['deliveredAt']))
          _infoRow('Realisasi', _dateTime(_s('deliveredAt'))),
        if (_hasValue(document['trackingNumber']))
          _infoRow('Nomor Pelacakan', _s('trackingNumber')),
        if (_hasValue(document['courier'])) _infoRow('Armada', _s('courier')),
        if (_hasValue(document['vehicleNumber']))
          _infoRow('Nomor Kendaraan', _s('vehicleNumber')),
        if (_hasValue(document['driverName']))
          _infoRow('Pengemudi', _s('driverName')),
        if (_hasValue(document['lrNumber']))
          _infoRow('Nomor LR', _s('lrNumber')),
        if (_hasValue(document['lrDate']))
          _infoRow('Tanggal LR', _date(_s('lrDate'))),
        if (document['quantitiesByUom'] case final Map quantities
            when quantities.isNotEmpty)
          _infoRow(
            'Kuantitas SO',
            quantities.entries
                .map(
                  (entry) => '${_formatQty(_number(entry.value))} ${entry.key}',
                )
                .join('\n'),
            last: true,
          ),
        if (_hasValue(document['recipientName']))
          _infoRow('Diterima Oleh', _s('recipientName'), last: true),
      ],
    ),
  );

  Widget _invoiceInformation() {
    final currency = _s('currency') == '-' ? 'IDR' : _s('currency');
    return _section(
      title: 'Informasi Invoice',
      child: Column(
        children: [
          _infoRow('Tanggal Invoice', _date(_s('postingDate'))),
          _infoRow('Jatuh Tempo', _date(_s('dueDate'))),
          if (_hasValue(document['paymentDate']))
            _infoRow('Tanggal Pembayaran', _date(_s('paymentDate'))),
          if (_isErp) ...[
            _infoRow(
              'Subtotal barang SO',
              _money(_n('orderSubtotal'), currency),
            ),
            if (_hasValue(document['paymentTermsTemplate']))
              _infoRow('Payment Term', _s('paymentTermsTemplate')),
            if (_hasValue(document['returnAgainst']))
              _infoRow('Retur dari', _s('returnAgainst')),
          ],
          _infoRow(
            _isErp ? 'Total Seluruh Invoice' : 'Total Invoice',
            _money(_n('grandTotal'), currency),
          ),
          _infoRow(
            _isErp ? 'Sisa Seluruh Invoice' : 'Sisa Tagihan',
            _money(_n('outstandingAmount'), currency),
            last: true,
            valueColor: _n('outstandingAmount') > 0
                ? AppColors.primaryColor
                : const Color(0xFF15803D),
          ),
        ],
      ),
    );
  }

  Widget _addressSection() {
    final destination = _hasValue(document['destination']);
    return _section(
      title: destination ? 'Alamat Tujuan' : 'Alamat Customer',
      child: Text(
        _s(destination ? 'destination' : 'customerAddress'),
        style: _style(
          10.5,
          FontWeight.w500,
          const Color(0xFF475569),
        ).copyWith(height: 1.45),
      ),
    );
  }

  Widget _itemsSection() {
    final currency = _s('currency') == '-' ? 'IDR' : _s('currency');
    return _section(
      title: _isErp && document['fullDelivery'] != true
          ? 'Barang Sales Order'
          : _isDelivery
          ? 'Barang Dikirim'
          : 'Rincian Tagihan',
      child: Column(
        children: [
          for (var index = 0; index < _items.length; index++) ...[
            _itemRow(_items[index], currency),
            if (index != _items.length - 1)
              const Divider(height: 20, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(Map<String, dynamic> item, String currency) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.inventory_2_outlined,
          size: 18,
          color: AppColors.primaryColor,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item['itemName']?.toString() ?? '-',
              style: _style(10.5, FontWeight.w700, const Color(0xFF1E293B)),
            ),
            const SizedBox(height: 2),
            Text(
              item['itemCode']?.toString() ?? '-',
              style: _style(9, FontWeight.w400, const Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${_formatQty(_number(item['qty']))} ${item['uom'] ?? '-'}',
            style: _style(10, FontWeight.w700, const Color(0xFF334155)),
          ),
          if (!_isDelivery) ...[
            const SizedBox(height: 2),
            Text(
              _money(_number(item['amount']), currency),
              style: _style(9, FontWeight.w600, AppColors.primaryColor),
            ),
          ],
        ],
      ),
    ],
  );

  Widget _infoRow(
    String label,
    String value, {
    bool last = false,
    Color valueColor = const Color(0xFF1E293B),
  }) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: _style(10, FontWeight.w400, const Color(0xFF64748B)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.left,
            style: _style(
              10.5,
              FontWeight.w600,
              valueColor,
            ).copyWith(height: 1.35),
          ),
        ),
      ],
    ),
  );

  Widget _section({required String title, required Widget child}) => _surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: _style(11.5, FontWeight.w700, const Color(0xFF1E293B)),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );

  Widget _surface({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFF1F5F9)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D0F172A),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

Widget _statusBadge(String status) {
  final normalized = status.toLowerCase();
  final success = normalized == 'delivered' || normalized == 'completed';
  final label = normalized == 'delivered' ? 'Terkirim' : status;
  final color = success ? const Color(0xFF15803D) : const Color(0xFFD97706);
  return Container(
    constraints: const BoxConstraints(maxWidth: 104),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(.1),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _style(8.5, FontWeight.w700, color),
    ),
  );
}

bool _hasValue(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isNotEmpty && text != '-';
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _date(String value) {
  final parsed = DateTime.tryParse(value);
  return parsed == null
      ? value
      : DateFormat('dd MMM yyyy', 'id_ID').format(parsed);
}

String _dateTime(String value) {
  final parsed = DateTime.tryParse(value);
  return parsed == null
      ? value
      : DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(parsed.toLocal());
}

String _money(double value, String currency) {
  final formatted = NumberFormat.decimalPattern('id_ID').format(value);
  return currency == 'IDR' ? 'Rp$formatted' : '$currency $formatted';
}

String _formatQty(double value) =>
    NumberFormat('#,##0.#########', 'id_ID').format(value);

TextStyle _style(double size, FontWeight weight, Color color) => TextStyle(
  fontFamily: AppFonts.primaryFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
);
