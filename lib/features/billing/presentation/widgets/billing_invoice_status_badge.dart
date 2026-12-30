import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:flutter/material.dart';

class BillingInvoiceStatusBadge extends StatelessWidget {
  const BillingInvoiceStatusBadge({
    super.key,
    required this.status,
    this.detailed = false,
  });

  final String status;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final (color, background, border) = switch (status) {
      'Paid' => (
        const Color(0xFF16803C),
        const Color(0xFFEAF8EE),
        const Color(0xFFB9E5C5),
      ),
      'Partly Paid' || 'Partially Paid' => (
        const Color(0xFFB7791F),
        const Color(0xFFFFF7E6),
        const Color(0xFFF6D38A),
      ),
      _ => (
        AppColors.primaryColor,
        const Color(0xFFFFF1F2),
        const Color(0xFFF7A8AD),
      ),
    };
    return Container(
      constraints: const BoxConstraints(maxWidth: 145),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        BillingInvoice.labelForStatus(status, detailed: detailed),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: AppFonts.primaryFont,
          fontSize: detailed ? 8.5 : 7.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
