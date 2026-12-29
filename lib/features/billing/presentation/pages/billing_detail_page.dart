import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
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

class _BillingDetailPageState extends State<BillingDetailPage> {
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
  Widget build(BuildContext context) {
    return CustomHeaderScaffold(
      title: 'Rincian Tagihan',
      showBackButton: true,
      headerHeight: 160,
      contentTop: 124,
      backgroundColor: const Color(0xFFF6F7F9),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: RefreshIndicator.noSpinner(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                Container(
                  decoration: AppCardStyles.major,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _invoice.invoiceNumber,
                        style: _style(16, FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _invoice.statusLabel,
                        style: _style(
                          11,
                          FontWeight.w600,
                          AppColors.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AppBalanceCard(
                  label: 'SISA TAGIHAN',
                  value: _money(_invoice.outstandingAmount),
                  tone: _invoice.isPaid
                      ? AppBalanceCardTone.success
                      : AppBalanceCardTone.brand,
                  size: AppBalanceCardSize.compact,
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: AppCardStyles.major,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informasi Tagihan',
                        style: _style(13, FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      _InfoRow('Perusahaan', _invoice.companyName),
                      _InfoRow(
                        'Cabang',
                        _invoice.branchCity.isEmpty
                            ? _invoice.branchName
                            : _invoice.branchCity,
                      ),
                      _InfoRow('Tanggal Invoice', _date(_invoice.postingDate)),
                      _InfoRow('Jatuh Tempo', _date(_invoice.dueDate)),
                      _InfoRow('Total Invoice', _money(_invoice.grandTotal)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Rincian barang, pembayaran, dan dokumen belum tersedia.',
                  style: _style(11, FontWeight.w500, const Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: _style(11, FontWeight.w500))),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            textAlign: TextAlign.end,
            style: _style(11, FontWeight.w600),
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
