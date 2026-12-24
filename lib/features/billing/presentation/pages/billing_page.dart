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
  const BillingPage({super.key});

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  static const _background = Color(0xFFF6F7F9);
  final _service = BillingService();
  BillingOverviewData? _data;
  String? _selectedBranchCode;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.loadOverview();
      if (!mounted) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Data tagihan belum dapat dimuat.';
      });
    }
  }

  List<BillingInvoice> _scopeInvoices(CustomerContext? scope) {
    if (scope == null) return const [];
    return (_data?.invoices ?? const [])
        .where(
          (invoice) => switch (scope.refType) {
            CustomerScopeType.gpid => invoice.gpid == scope.refId,
            CustomerScopeType.gcid => invoice.companyId == scope.refId,
            CustomerScopeType.bcid => invoice.bcid == scope.refId,
          },
        )
        .toList(growable: false)
      ..sort(
        (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(
          b.dueDate ?? DateTime(2100),
        ),
      );
  }

  List<BillingInvoice> _visibleInvoices(CustomerContext? scope) {
    return _scopeInvoices(scope)
        .where(
          (invoice) =>
              _selectedBranchCode == null ||
              invoice.branchCode == _selectedBranchCode,
        )
        .toList(growable: false);
  }

  Future<void> _pickCompany() async {
    final cubit = context.read<ActiveCompanyCubit>();
    final before = cubit.state is ActiveCompanyReady
        ? (cubit.state as ActiveCompanyReady).activeContext?.identity
        : null;
    await showCompanyPickerDialog(context);
    if (!mounted) return;
    final after = cubit.state is ActiveCompanyReady
        ? (cubit.state as ActiveCompanyReady).activeContext?.identity
        : null;
    if (before != after) setState(() => _selectedBranchCode = null);
  }

  Future<void> _pickBranch(Map<String, String> branches) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _BranchPickerSheet(branches: branches, selected: _selectedBranchCode),
    );
    if (!mounted || selected == null) return;
    setState(
      () => _selectedBranchCode = selected == _BranchPickerSheet.allValue
          ? null
          : selected,
    );
  }

  @override
  Widget build(BuildContext context) {
    final companyState = context.watch<ActiveCompanyCubit>().state;
    final scope = companyState is ActiveCompanyReady
        ? companyState.activeContext
        : null;
    return CustomHeaderScaffold(
      title: 'Tagihan Anda',
      showBackButton: true,
      headerHeight: 160,
      contentTop: 124,
      backgroundColor: _background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _buildBody(scope, companyState),
        ),
      ),
    );
  }

  Widget _buildBody(CustomerContext? scope, ActiveCompanyState companyState) {
    if (_loading || companyState is ActiveCompanyLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }
    if (_error != null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: RefreshViewport(
          child: _MessageState(
            icon: Icons.cloud_off_rounded,
            title: 'Tagihan belum dapat dimuat',
            message: _error!,
            actionLabel: 'Coba Lagi',
            onAction: _load,
          ),
        ),
      );
    }
    if (scope == null) {
      return RefreshIndicator(
        onRefresh: _load,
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

    final scoped = _scopeInvoices(scope);
    final invoices = _visibleInvoices(scope);
    final branches = <String, String>{};
    for (final invoice in scoped) {
      branches[invoice.branchCode] = invoice.branchCity;
    }
    final total = scoped.fold<double>(
      0,
      (value, invoice) => value + invoice.outstandingAmount,
    );
    final overdue = scoped
        .where((invoice) => _isOverdue(invoice, _data!.asOfDate))
        .fold<double>(0, (value, invoice) => value + invoice.outstandingAmount);
    final dueSoon = scoped
        .where((invoice) => _isDueSoon(invoice, _data!.asOfDate))
        .fold<double>(0, (value, invoice) => value + invoice.outstandingAmount);
    final settled = scoped.isNotEmpty && total <= 0;

    return RefreshIndicator(
      color: AppColors.primaryColor,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _CompanyCard(scope: scope, onChange: _pickCompany),
          const SizedBox(height: 10),
          AppBalanceCard(
            label: 'TOTAL TAGIHAN',
            value: _rupiah(total),
            semanticLabel: 'Total tagihan ${_rupiah(total)}',
            tone: settled
                ? AppBalanceCardTone.success
                : AppBalanceCardTone.brand,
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
            value: _selectedBranchCode == null
                ? 'Semua Cabang'
                : branches[_selectedBranchCode] ?? _selectedBranchCode!,
            onTap: () => _pickBranch(branches),
          ),
          const SizedBox(height: 10),
          if (invoices.isEmpty)
            const _InlineEmptyState()
          else
            for (var index = 0; index < invoices.length; index++) ...[
              _InvoiceCard(
                invoice: invoices[index],
                asOfDate: _data!.asOfDate,
                onTap: () => _openDetail(invoices[index]),
              ),
              if (index != invoices.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  void _openDetail(BillingInvoice invoice) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BillingDetailPage(invoice: invoice, asOfDate: _data!.asOfDate),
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
  const _BranchFilterField({required this.value, required this.onTap});
  final String value;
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
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class _BranchPickerSheet extends StatefulWidget {
  const _BranchPickerSheet({required this.branches, required this.selected});
  static const allValue = '__all__';

  final Map<String, String> branches;
  final String? selected;

  @override
  State<_BranchPickerSheet> createState() => _BranchPickerSheetState();
}

class _BranchPickerSheetState extends State<_BranchPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.toLowerCase();
    final entries =
        widget.branches.entries
            .where(
              (entry) =>
                  query.isEmpty ||
                  entry.key.toLowerCase().contains(query) ||
                  entry.value.toLowerCase().contains(query),
            )
            .toList()
          ..sort((a, b) => a.value.compareTo(b.value));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.sizeOf(context).height * .78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Pilih Cabang', style: _textStyle(15, FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              'Pilih cabang untuk menyaring dokumen tagihan.',
              style: _textStyle(10, FontWeight.w400, const Color(0xFF64748B)),
            ),
            if (widget.branches.length > 6) ...[
              const SizedBox(height: 14),
              TextField(
                autofocus: false,
                onChanged: (value) => setState(() => _query = value.trim()),
                style: _textStyle(11, FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Cari kota atau ',
                  hintStyle: _textStyle(
                    10,
                    FontWeight.w400,
                    const Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, size: 19),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (query.isEmpty)
                    _BranchOption(
                      title: 'Semua Cabang',
                      subtitle: '${widget.branches.length} cabang',
                      selected: widget.selected == null,
                      onTap: () => Navigator.of(
                        context,
                      ).pop(_BranchPickerSheet.allValue),
                    ),
                  for (final entry in entries)
                    _BranchOption(
                      title: 'Ekatunggal ${entry.value}',
                      subtitle: entry.key,
                      selected: widget.selected == entry.key,
                      onTap: () => Navigator.of(context).pop(entry.key),
                    ),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'Cabang tidak ditemukan.',
                          style: _textStyle(
                            10,
                            FontWeight.w500,
                            const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BranchOption extends StatelessWidget {
  const _BranchOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 19,
            color: selected ? AppColors.primaryColor : const Color(0xFF64748B),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _textStyle(
                    10.5,
                    selected ? FontWeight.w700 : FontWeight.w600,
                    selected ? AppColors.primaryColor : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: _textStyle(
                    8.5,
                    FontWeight.w400,
                    const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: selected ? AppColors.primaryColor : const Color(0xFFCBD5E1),
          ),
        ],
      ),
    ),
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
    final settled = !invoice.isOutstanding;
    final overdue = _isOverdue(invoice, asOfDate);
    final days = invoice.dueDate == null
        ? 0
        : invoice.dueDate!.difference(asOfDate).inDays;
    final dueLabel = settled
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
                      if (settled) ...[
                        const SizedBox(height: 1),
                        Text(
                          'Lunas',
                          style: _textStyle(
                            8,
                            FontWeight.w700,
                            const Color(0xFF16803C),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _rupiah(
                    settled ? invoice.grandTotal : invoice.outstandingAmount,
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
