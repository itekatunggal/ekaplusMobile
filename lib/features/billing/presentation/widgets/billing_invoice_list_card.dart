import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/theme/app_card_styles.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BillingInvoiceListCard extends StatelessWidget {
  const BillingInvoiceListCard({
    super.key,
    required this.invoiceNumber,
    required this.dueDate,
    required this.asOfDate,
    required this.status,
    required this.grandTotal,
    required this.outstandingAmount,
    required this.onTap,
    this.currency = 'IDR',
  });

  final String invoiceNumber, status, currency;
  final DateTime? dueDate;
  final DateTime asOfDate;
  final double grandTotal, outstandingAmount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dueDate = this.dueDate;
    final isPaid = status == 'Paid';
    final isReturn = status == 'Return' || status == 'Credit Note';
    final dueLabel = dueDate == null
        ? 'Jatuh tempo belum tersedia'
        : 'Jatuh tempo ${_date(dueDate)}';
    final days = dueDate == null
        ? null
        : DateTime.utc(dueDate.year, dueDate.month, dueDate.day)
              .difference(
                DateTime.utc(asOfDate.year, asOfDate.month, asOfDate.day),
              )
              .inDays;
    const mutedColor = Color(0xFF64748B);
    const paidColor = Color(0xFF15803D);
    const dueSoonColor = Color(0xFFB45309);
    const overdueColor = AppColors.primaryColor;
    final accentColor = isPaid ? paidColor : AppColors.primaryColor;
    final (statusLabel, statusColor) = switch (days) {
      _ when isReturn => ('Retur', overdueColor),
      _ when isPaid => ('Lunas', paidColor),
      null => (null, mutedColor),
      < 0 => ('Terlambat ${-days} hari', overdueColor),
      0 => ('Jatuh tempo hari ini', dueSoonColor),
      <= 3 => ('$days hari lagi', dueSoonColor),
      _ => ('$days hari lagi', mutedColor),
    };
    final hasOutstanding = outstandingAmount > 0;
    final amount = NumberFormat.currency(
      locale: 'id_ID',
      symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
      decimalDigits: currency == 'IDR' ? 0 : 2,
    ).format(hasOutstanding ? outstandingAmount : grandTotal);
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isPaid
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFFE9ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: accentColor,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoiceNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(13, FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dueLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(10, FontWeight.w500, mutedColor),
                      ),
                      if (statusLabel != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _textStyle(9, FontWeight.w600, statusColor),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  amount,
                  semanticsLabel: hasOutstanding
                      ? 'Sisa seluruh invoice $amount'
                      : 'Total seluruh invoice $amount',
                  style: _textStyle(12, FontWeight.w700, accentColor),
                ),
                const SizedBox(width: 7),
                Icon(Icons.arrow_forward_rounded, size: 17, color: accentColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _date(DateTime? date) =>
    date == null ? '-' : DateFormat('dd MMM yyyy', 'id_ID').format(date);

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
