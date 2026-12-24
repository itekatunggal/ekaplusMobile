import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/presentation/pages/sales_order_document_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class BillingDetailPage extends StatefulWidget {
  const BillingDetailPage({
    super.key,
    required this.invoice,
    required this.asOfDate,
  });

  final BillingInvoice invoice;
  final DateTime asOfDate;

  @override
  State<BillingDetailPage> createState() => _BillingDetailPageState();
}

class _BillingDetailPageState extends State<BillingDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  late BillingInvoice invoice = widget.invoice;
  late DateTime _asOfDate = widget.asOfDate;

  Future<void> _refresh() async {
    try {
      final result = await BillingService().loadOverview();
      final updated = result.invoices.singleWhere(
        (item) => item.id == invoice.id && item.bcid == invoice.bcid,
      );
      if (!mounted) return;
      setState(() {
        invoice = updated;
        _asOfDate = result.asOfDate;
      });
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Tagihan gagal diperbarui.',
          type: AppSnackbarType.error,
        );
      }
    }
  }

  Map<String, dynamic> get raw => invoice.raw;
  List<Map<String, dynamic>> get items => _maps(raw['items']);
  List<Map<String, dynamic>> get payments => _maps(raw['payments']);
  Map<String, dynamic> get payment => _map(raw['payment_instruction']);
  Map<String, dynamic> get contact => _map(raw['contact']);
  Map<String, dynamic> get document => _map(raw['document']);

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

  @override
  Widget build(BuildContext context) {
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
                child: _InvoiceOverviewCard(
                  invoice: invoice,
                  statusLabel: !invoice.isOutstanding
                      ? 'Lunas'
                      : invoice.paidAmount > 0
                      ? 'Bayar Sebagian'
                      : 'Belum Bayar',
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AppBalanceCard(
                  label: 'SISA TAGIHAN',
                  value: _money(invoice.outstandingAmount),
                  semanticLabel:
                      'Sisa tagihan ${_money(invoice.outstandingAmount)}',
                  tone: invoice.isOutstanding
                      ? AppBalanceCardTone.brand
                      : AppBalanceCardTone.success,
                  footer: _BillingProgressFooter(invoice: invoice),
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
                    labelStyle: _style(9, FontWeight.w700, Colors.white),
                    unselectedLabelStyle: _style(
                      9,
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
                    RefreshIndicator(onRefresh: _refresh, child: _summaryTab()),
                    RefreshIndicator(onRefresh: _refresh, child: _itemsTab()),
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _paymentsTab(),
                    ),
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _documentsTab(),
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

  Widget _summaryTab() {
    final days = invoice.dueDate?.difference(_asOfDate).inDays;
    final settled = !invoice.isOutstanding;
    final overdue = days != null && days < 0 && invoice.isOutstanding;
    final dueLabel = settled
        ? 'Tagihan sudah lunas'
        : days == null
        ? 'Tanggal jatuh tempo belum tersedia'
        : overdue
        ? 'Lewat jatuh tempo ${days.abs()} hari'
        : days == 0
        ? 'Jatuh tempo hari ini'
        : 'Jatuh tempo dalam $days hari';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
      children: [
        _StatusBanner(overdue: overdue, settled: settled, label: dueLabel),
        const SizedBox(height: 14),
        _Section(
          title: 'Informasi Tagihan',
          children: [
            _InfoRow(label: 'Nomor Invoice', value: invoice.invoiceNumber),
            _InfoRow(
              label: 'Tanggal Invoice',
              value: _date(invoice.postingDate),
            ),
            _InfoRow(label: 'Jatuh Tempo', value: _date(invoice.dueDate)),
            _InfoRow(
              label: 'Termin',
              value: '${_int(raw['payment_term_days'])} hari',
            ),
            _InfoRow(label: 'Status', value: _statusLabel(invoice.status)),
            _InfoRow(label: 'Cabang', value: invoice.branchName, last: true),
          ],
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Ringkasan Nilai',
          children: [
            _InfoRow(label: 'Subtotal', value: _money(raw['subtotal'])),
            _InfoRow(label: 'Diskon', value: _money(raw['discount_amount'])),
            _InfoRow(label: 'Pajak', value: _money(raw['tax_amount'])),
            _InfoRow(
              label: 'Total Invoice',
              value: _money(invoice.grandTotal),
              emphasized: true,
            ),
            _InfoRow(label: 'Sudah Dibayar', value: _money(invoice.paidAmount)),
            _InfoRow(
              label: 'Nota Kredit',
              value: _money(raw['credit_note_amount']),
            ),
            _InfoRow(
              label: 'Sisa Tagihan',
              value: _money(invoice.outstandingAmount),
              emphasized: true,
              last: true,
            ),
          ],
        ),
        if (_string(raw['notes'], fallback: '').isNotEmpty) ...[
          const SizedBox(height: 14),
          _Section(
            title: 'Catatan',
            children: [
              Text(
                _string(raw['notes']),
                style: _style(10, FontWeight.w400, const Color(0xFF475569)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _itemsTab() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
    children: [
      if (items.isEmpty)
        const _EmptyTab(
          icon: Icons.inventory_2_outlined,
          message: 'Tidak ada item pada tagihan ini.',
        )
      else ...[
        Text('Rincian Barang', style: _style(12, FontWeight.w700)),
        const SizedBox(height: 8),
        for (var index = 0; index < items.length; index++) ...[
          _ItemCard(item: items[index]),
          if (index != items.length - 1) const SizedBox(height: 8),
        ],
      ],
    ],
  );

  Widget _paymentsTab() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
    children: [
      _Section(
        title: 'Instruksi Pembayaran',
        children: [
          _InfoRow(label: 'Metode', value: _title(_string(payment['method']))),
          _InfoRow(label: 'Bank', value: _string(payment['bank_name'])),
          _InfoRow(
            label: 'Rekening',
            value: _string(payment['account_number_masked']),
          ),
          _InfoRow(label: 'Atas Nama', value: _string(payment['account_name'])),
          _CopyRow(
            label: 'Referensi Transfer',
            value: _string(payment['reference_required']),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (payments.isEmpty)
        const _EmptyTab(
          icon: Icons.payments_outlined,
          message: 'Belum ada pembayaran yang tercatat.',
        )
      else
        _Section(
          title: 'Riwayat Pembayaran (${payments.length})',
          padding: EdgeInsets.zero,
          children: [
            for (var index = 0; index < payments.length; index++)
              _PaymentRow(
                payment: payments[index],
                last: index == payments.length - 1,
              ),
          ],
        ),
    ],
  );

  Widget _documentsTab() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
    children: [
      Text('Referensi Dokumen', style: _style(12, FontWeight.w700)),
      const SizedBox(height: 8),
      // _ReferenceDocumentCard(
      //   icon: Icons.shopping_cart_checkout_rounded,
      //   type: 'PURCHASE ORDER',
      //   number: _string(raw['purchase_order_number']),
      //   subtitle: _dateValue(raw['purchase_order_date']),
      // ),
      for (final number in _strings(raw['sales_order_numbers'])) ...[
        const SizedBox(height: 8),
        _ReferenceDocumentCard(
          icon: Icons.assignment_outlined,
          type: 'PESANAN ANDA',
          number: number,
          subtitle: 'Lihat rincian pesanan',
          onTap: () => _openSalesOrder(number),
        ),
      ],
      for (final number in _strings(raw['delivery_note_numbers'])) ...[
        const SizedBox(height: 8),
        _ReferenceDocumentCard(
          icon: Icons.local_shipping_outlined,
          type: 'SURAT JALAN',
          number: number,
          subtitle: 'Lihat rincian pengiriman',
          onTap: () => _openDeliveryNote(number),
        ),
      ],
      const SizedBox(height: 8),
      _ReferenceDocumentCard(
        icon: Icons.receipt_long_outlined,
        type: 'PEMBAYARAN',
        number: _string(document['payment_document_number']),
        subtitle: _documentAvailability(document['payment_document_url']),
      ),
    ],
  );

  String _documentAvailability(Object? value) {
    return _string(value, fallback: '').isEmpty ? 'Belum tersedia' : 'Tersedia';
  }

  Future<void> _openSalesOrder(String number) async {
    try {
      final overview = await SalesOrderService().loadOverview();
      if (!mounted) return;
      final order = overview.orders
          .where((item) => item.name == number)
          .firstOrNull;
      final detail = order?.toDetailMap() ?? _fallbackSalesOrder(number);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SalesOrderDetailPage(salesOrder: detail),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Detail Sales Order belum dapat dimuat.',
        type: AppSnackbarType.error,
      );
    }
  }

  Future<Map<String, dynamic>?> _findDeliveryNote(String number) async {
    final overview = await SalesOrderService().loadOverview();
    for (final order in overview.orders.where(
      (order) => order.bcid == invoice.bcid,
    )) {
      for (final note in _maps(order.toDetailMap()['deliveryNotes'])) {
        if (_string(note['document'], fallback: '') == number) return note;
      }
    }
    return null;
  }

  Future<void> _openDeliveryNote(String number) async {
    try {
      final found = await _findDeliveryNote(number);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SalesOrderDeliveryNoteDetailPage(
            document: found ?? _fallbackDeliveryNote(number),
            reload: () => _findDeliveryNote(number),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Detail Delivery Note belum dapat dimuat.',
        type: AppSnackbarType.error,
      );
    }
  }

  Map<String, dynamic> _fallbackSalesOrder(String number) => {
    'name': number,
    'customer': _string(raw['customer_code']),
    'customerName': invoice.companyName,
    'transactionDate': _string(raw['purchase_order_date']),
    'deliveryDate': _string(raw['posting_date']),
    'status': 'delivered',
    'deliveryStatus': 'Fully Delivered',
    'billingStatus': 'Fully Billed',
    'perDelivered': 100,
    'perBilled': 100,
    'grandTotal': invoice.grandTotal,
    'currency': invoice.currency,
    'customerPoNo': _string(raw['purchase_order_number']),
    'customerPoDate': _string(raw['purchase_order_date']),
    'paymentTermDays': _int(raw['payment_term_days']),
    'shippingAddress': _string(raw['shipping_address']),
    'items': items
        .map(
          (item) => <String, dynamic>{
            'rowId': _string(item['item_code']),
            'itemCode': _string(item['item_code']),
            'itemName': _string(item['item_name']),
            'description': _string(item['description']),
            'qty': item['qty'],
            'uom': item['uom'],
            'date': raw['posting_date'],
            'deliveredQty': item['qty'],
            'remainingQty': 0,
            'pendingDeliveryQty': 0,
            'overDeliveredQty': 0,
            'isOverdue': false,
            'overdueDays': 0,
            'rate': item['rate'],
            'amount': item['amount'],
            'image': '-',
          },
        )
        .toList(growable: false),
    'itemSummary': {
      'totalRows': items.length,
      'pendingRows': 0,
      'remainingRows': 0,
      'overdueRows': 0,
    },
    'deliveryNotes': _strings(
      raw['delivery_note_numbers'],
    ).map(_fallbackDeliveryNote).toList(growable: false),
    'salesInvoices': const <Map<String, dynamic>>[],
  };

  Map<String, dynamic> _fallbackDeliveryNote(String number) {
    final mappedItems = items
        .map(
          (item) => <String, dynamic>{
            'itemCode': _string(item['item_code']),
            'itemName': _string(item['item_name']),
            'qty': item['qty'],
            'uom': item['uom'],
            'amount': item['amount'],
          },
        )
        .toList(growable: false);
    final totalQty = items.fold<double>(
      0,
      (value, item) => value + _number(item['qty']),
    );
    return {
      'document': number,
      'postingDate': _string(raw['posting_date']),
      'scheduledDate': _string(raw['posting_date']),
      'deliveredAt': '-',
      'status': 'Delivered',
      'recipientName': _string(contact['name']),
      'destination': _string(raw['shipping_address']),
      'courier': '-',
      'vehicleNumber': '-',
      'trackingNumber': '-',
      'totalQty': totalQty,
      'itemCount': mappedItems.length,
      'currency': invoice.currency,
      'items': mappedItems,
    };
  }
}

class _InvoiceOverviewCard extends StatelessWidget {
  const _InvoiceOverviewCard({
    required this.invoice,
    required this.statusLabel,
  });

  final BillingInvoice invoice;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final settled = !invoice.isOutstanding;
    final partlyPaid = invoice.paidAmount > 0;
    final statusColor = settled
        ? const Color(0xFF16803C)
        : partlyPaid
        ? const Color(0xFFB7791F)
        : AppColors.primaryColor;
    final statusBackground = settled
        ? const Color(0xFFEAF8EE)
        : partlyPaid
        ? const Color(0xFFFFF7E6)
        : const Color(0xFFFFF1F2);
    final statusBorder = settled
        ? const Color(0xFFB9E5C5)
        : partlyPaid
        ? const Color(0xFFF6D38A)
        : const Color(0xFFF7A8AD);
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style(11, FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invoice.companyName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style(8, FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusBorder),
                  ),
                  child: Text(
                    statusLabel,
                    style: _style(7.5, FontWeight.w600, statusColor),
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
      Text(label, style: _style(8, FontWeight.w500, const Color(0xFF64748B))),
      const SizedBox(height: 2),
      Text(
        value,
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
        style: _style(
          9,
          FontWeight.w700,
          emphasized ? AppColors.primaryColor : const Color(0xFF0F172A),
        ),
      ),
    ],
  );
}

class _BillingProgressFooter extends StatelessWidget {
  const _BillingProgressFooter({required this.invoice});

  final BillingInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final settled = !invoice.isOutstanding;
    final foreground = settled ? const Color(0xFF0A5A24) : Colors.white;
    final total = invoice.grandTotal <= 0 ? 1.0 : invoice.grandTotal;
    final paidRatio = settled
        ? 1.0
        : (invoice.paidAmount / total).clamp(0.0, 1.0);
    final remainingRatio = (invoice.outstandingAmount / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Tagihan: ${_money(invoice.grandTotal)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _style(8.5, FontWeight.w600, foreground),
        ),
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
                  if (paidRatio > 0)
                    Container(
                      width: constraints.maxWidth * paidRatio,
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
        Row(
          children: [
            Expanded(
              child: Text(
                settled
                    ? 'Pembayaran sudah 100%'
                    : invoice.paidAmount > 0
                    ? '${_money(invoice.paidAmount)} sudah dibayar'
                    : 'Belum ada pembayaran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(
                  7.5,
                  FontWeight.w600,
                  settled
                      ? const Color(0xFF16803C)
                      : invoice.paidAmount > 0
                      ? const Color(0xFF57E4B1)
                      : Colors.white,
                ),
              ),
            ),
            Text(
              'Sisa ${(remainingRatio * 100).round()}%',
              style: _style(7.5, FontWeight.w700, foreground),
            ),
          ],
        ),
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
          style: _style(10, FontWeight.w500, const Color(0xFF64748B)),
        ),
      ],
    ),
  );
}

class _ReferenceDocumentCard extends StatelessWidget {
  const _ReferenceDocumentCard({
    required this.icon,
    required this.type,
    required this.number,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String type;
  final String number;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppCardStyles.compact.copyWith(
      border: Border.all(color: const Color(0xFFF1F5F9)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 21, color: AppColors.primaryColor),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type,
                      style: _style(
                        8,
                        FontWeight.w700,
                        const Color(0xFF64748B),
                      ).copyWith(letterSpacing: .3),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      number,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(10.5, FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style(
                        8.5,
                        FontWeight.w400,
                        const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.primaryColor,
                ),
              ],
            ],
          ),
        ),
      ),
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
              10,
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
  const _Section({
    required this.title,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(14, 2, 14, 12),
  });
  final String title;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppCardStyles.major,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
          child: Text(title, style: _style(12, FontWeight.w700)),
        ),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        Padding(
          padding: padding,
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
    padding: const EdgeInsets.symmetric(vertical: 9),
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
            style: _style(9.5, FontWeight.w400, const Color(0xFF64748B)),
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
              emphasized ? 10.5 : 9.5,
              emphasized ? FontWeight.w700 : FontWeight.w600,
              emphasized ? AppColors.primaryColor : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: _style(9.5, FontWeight.w400, const Color(0xFF64748B)),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: _style(9.5, FontWeight.w700),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'Salin referensi',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (!context.mounted) return;
            AppSnackbar.show(
              context,
              message: 'Referensi transfer disalin',
              type: AppSnackbarType.success,
            );
          },
          icon: const Icon(
            Icons.copy_rounded,
            size: 16,
            color: AppColors.primaryColor,
          ),
        ),
      ],
    ),
  );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: AppCardStyles.compact.copyWith(
      border: Border.all(color: const Color(0xFFF4D5D8)),
    ),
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
            Icons.view_in_ar_outlined,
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
                _string(item['item_name']),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(10.5, FontWeight.w700),
              ),
              const SizedBox(height: 1),
              Text.rich(
                TextSpan(
                  text: 'Jumlah: ',
                  children: [
                    TextSpan(
                      text: _quantity(item['qty']),
                      style: const TextStyle(color: AppColors.primaryColor),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(8, FontWeight.w500),
              ),
              const SizedBox(height: 1),
              Text(
                'Harga satuan: ${_money(item['rate'])}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(7.5, FontWeight.w400),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            _money(item['amount']),
            style: _style(10.5, FontWeight.w700, AppColors.primaryColor),
          ),
        ),
      ],
    ),
  );
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.last});
  final Map<String, dynamic> payment;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF059669),
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _string(payment['payment_id']),
                style: _style(9.5, FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '${_dateValue(payment['payment_date'])} • ${_string(payment['method'])}',
                style: _style(8.5, FontWeight.w400, const Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        Text(
          _money(payment['amount']),
          style: _style(9.5, FontWeight.w700, const Color(0xFF059669)),
        ),
      ],
    ),
  );
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false)
    : const [];

List<String> _strings(Object? value) => value is List
    ? value.map((item) => item.toString()).toList(growable: false)
    : const [];

String _string(Object? value, {String fallback = '-'}) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

int _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

String _date(DateTime? value) =>
    value == null ? '-' : DateFormat('dd MMMM yyyy', 'id_ID').format(value);

String _dateValue(Object? value) =>
    _date(DateTime.tryParse(value?.toString() ?? ''));

String _money(Object? value) {
  final number = value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '') ?? 0;
  return NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(number);
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _quantity(Object? value) {
  final number = value is num
      ? value
      : num.tryParse(value?.toString() ?? '') ?? 0;
  return number % 1 == 0 ? number.toInt().toString() : number.toString();
}

String _statusLabel(String value) => switch (value) {
  'overdue' => 'Lewat Jatuh Tempo',
  'due_soon' => 'Segera Jatuh Tempo',
  'open' => 'Belum Dibayar',
  'partly_paid' => 'Dibayar Sebagian',
  'paid' => 'Lunas',
  _ => _title(value),
};

String _title(String value) => value
    .replaceAll('_', ' ')
    .split(' ')
    .where((word) => word.isNotEmpty)
    .map((word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
    .join(' ');

TextStyle _style(
  double size,
  FontWeight weight, [
  Color color = const Color(0xFF0F172A),
]) => TextStyle(
  fontFamily: AppFonts.primaryFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.35,
);
