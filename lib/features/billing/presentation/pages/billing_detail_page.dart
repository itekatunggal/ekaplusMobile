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
    required this.reload,
  });

  final BillingInvoice invoice;
  final Future<BillingInvoice> Function() reload;

  @override
  State<BillingDetailPage> createState() => _BillingDetailPageState();
}

class _BillingDetailPageState extends State<BillingDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late BillingInvoice _invoice = widget.invoice;

  Future<void> _refresh() async {
    try {
      final invoice = await widget.reload();
      if (mounted) setState(() => _invoice = invoice);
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
                child: _InvoiceOverviewCard(invoice: _invoice),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AppBalanceCard(
                  label: 'SISA TAGIHAN',
                  value: _money(_invoice.outstandingAmount),
                  semanticLabel:
                      'Sisa tagihan ${_money(_invoice.outstandingAmount)}',
                  tone: _invoice.isOutstanding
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
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _unavailableTab(
                        Icons.inventory_2_outlined,
                        'Rincian barang belum tersedia.',
                      ),
                    ),
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _unavailableTab(
                        Icons.payments_outlined,
                        'Data pembayaran belum tersedia.',
                      ),
                    ),
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: _unavailableTab(
                        Icons.description_outlined,
                        'Dokumen tagihan belum tersedia.',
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

  Widget _summaryTab() {
    final today = DateTime.now();
    final due = _invoice.dueDate;
    final days = due == null
        ? null
        : DateTime.utc(
            due.year,
            due.month,
            due.day,
          ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    final settled = _invoice.isPaid;
    final overdue = _invoice.isOutstanding && days != null && days < 0;
    final dueLabel = settled
        ? 'Tagihan sudah lunas'
        : !_invoice.isOutstanding
        ? 'Tidak ada sisa tagihan'
        : days == null
        ? 'Tanggal jatuh tempo belum tersedia'
        : days < 0
        ? 'Lewat jatuh tempo ${days.abs()} hari'
        : days == 0
        ? 'Jatuh tempo hari ini'
        : 'Jatuh tempo dalam $days hari';
    final branch = _invoice.branchCity.isEmpty
        ? _invoice.branchName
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
            const _InfoRow(label: 'Termin', value: '-'),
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
            const _InfoRow(label: 'Subtotal', value: '-'),
            const _InfoRow(label: 'Diskon', value: '-'),
            const _InfoRow(label: 'Pajak', value: '-'),
            _InfoRow(
              label: 'Total Invoice',
              value: _money(_invoice.grandTotal),
              emphasized: true,
            ),
            const _InfoRow(label: 'Sudah Dibayar', value: '-'),
            const _InfoRow(label: 'Nota Kredit', value: '-'),
            _InfoRow(
              label: 'Sisa Tagihan',
              value: _money(_invoice.outstandingAmount),
              emphasized: true,
              last: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _unavailableTab(IconData icon, String message) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
    children: [_EmptyTab(icon: icon, message: message)],
  );
}

class _InvoiceOverviewCard extends StatelessWidget {
  const _InvoiceOverviewCard({required this.invoice});

  final BillingInvoice invoice;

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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style(11, FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invoice.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style(8, FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                BillingInvoiceStatusBadge(status: invoice.status),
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
    final remainingRatio = invoice.grandTotal > 0
        ? (invoice.outstandingAmount / invoice.grandTotal).clamp(0.0, 1.0)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Tagihan: ${_money(invoice.grandTotal)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _style(8.5, FontWeight.w600, foreground),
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
            style: _style(7.5, FontWeight.w700, foreground),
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
          style: _style(10, FontWeight.w500, const Color(0xFF64748B)),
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
          child: Text(title, style: _style(12, FontWeight.w700)),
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

String _money(double value) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
).format(value);

String _date(DateTime? value) =>
    value == null ? '-' : DateFormat('dd MMM yyyy', 'id_ID').format(value);
