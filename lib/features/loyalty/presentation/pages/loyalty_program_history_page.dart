import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_program_history.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_program_history_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_program_history_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/widgets/company_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class LoyaltyProgramHistoryPage extends StatefulWidget {
  const LoyaltyProgramHistoryPage({super.key, required this.scope});

  final CustomerContext scope;

  @override
  State<LoyaltyProgramHistoryPage> createState() =>
      _LoyaltyProgramHistoryPageState();
}

class _LoyaltyProgramHistoryPageState extends State<LoyaltyProgramHistoryPage> {
  LoyaltyProgramStatus? _filter;

  Future<void> _pickCompany() async {
    final companyCubit = context.read<ActiveCompanyCubit>();
    final before = companyCubit.state is ActiveCompanyReady
        ? (companyCubit.state as ActiveCompanyReady).activeContext?.identity
        : null;
    await showCompanyPickerDialog(context);
    if (!mounted) return;
    final companyState = companyCubit.state;
    final selected = companyState is ActiveCompanyReady
        ? companyState.activeContext
        : null;
    if (selected == null || selected.identity == before) return;
    context.pushReplacementNamed(
      'loyalty-program-history',
      extra: {'scope': selected},
    );
  }

  @override
  Widget build(BuildContext context) => CustomHeaderScaffold(
    title: 'Riwayat Program Loyalty',
    subtitle: widget.scope.displayName,
    showBackButton: true,
    body: BlocBuilder<LoyaltyProgramHistoryCubit, LoyaltyProgramHistoryState>(
      builder: (context, state) {
        if (state.status == LoyaltyProgramHistoryStatus.loading &&
            state.result == null) {
          return const _LoadingView();
        }
        if (state.status == LoyaltyProgramHistoryStatus.failure) {
          return AppRefresh(
            onRefresh: context.read<LoyaltyProgramHistoryCubit>().load,
            child: RefreshViewport(
              child: _ErrorView(
                onRetry: context.read<LoyaltyProgramHistoryCubit>().load,
              ),
            ),
          );
        }
        final cubit = context.read<LoyaltyProgramHistoryCubit>();
        final result = state.result;
        if (result == null) return const _LoadingView();
        final rows = _filter == null
            ? result.items
            : result.items.where((item) => item.status == _filter).toList();
        return AppRefresh(
          onRefresh: context.read<LoyaltyProgramHistoryCubit>().load,
          child: ListView(
            key: const PageStorageKey('loyalty-program-history'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              _ScopeCard(scope: widget.scope, onChange: _pickCompany),
              const SizedBox(height: 12),
              if (result.items.isNotEmpty) ...[
                _SummaryCard(
                  total: result.items.length,
                  active: result.activeCount,
                  completed: result.completedCount,
                  point: result.totalEarnedPoint,
                ),
                const SizedBox(height: 14),
                _FilterRow(
                  selected: _filter,
                  onChanged: (value) => setState(() => _filter = value),
                ),
                const SizedBox(height: 10),
              ],
              if (result.items.isEmpty)
                _EmptyView(scope: widget.scope)
              else if (rows.isEmpty)
                const _FilteredEmptyView()
              else
                ...rows.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ProgramCard(
                      item: item,
                      showCompany: !widget.scope.isBranch,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              BlocBuilder<
                                LoyaltyProgramHistoryCubit,
                                LoyaltyProgramHistoryState
                              >(
                                bloc: cubit,
                                builder: (_, state) {
                                  final current = state.result?.items
                                      .where(
                                        (entry) =>
                                            entry.participationId ==
                                            item.participationId,
                                      )
                                      .firstOrNull;
                                  return AppRefresh(
                                    onRefresh: cubit.load,
                                    child: LoyaltyProgramHistoryDetailPage(
                                      item: current ?? item,
                                    ),
                                  );
                                },
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _ScopeCard extends StatelessWidget {
  const _ScopeCard({required this.scope, required this.onChange});
  final CustomerContext scope;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration,
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF1F2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.apartment_rounded,
            color: AppColors.primaryColor,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('DATA UNTUK', style: _eyebrow),
              const SizedBox(height: 2),
              Text(
                scope.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                scope.refType == CustomerScopeType.gpid
                    ? 'Mencakup semua perusahaan dan cabang dalam grup'
                    : scope.refType == CustomerScopeType.gcid
                    ? 'Mencakup semua cabang dalam perusahaan'
                    : 'Hanya riwayat BC yang sedang dipilih',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 9),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: onChange,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryColor,
            side: const BorderSide(color: AppColors.primaryColor),
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            textStyle: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          child: const Text('Ganti'),
        ),
      ],
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.total,
    required this.active,
    required this.completed,
    required this.point,
  });
  final int total;
  final int active;
  final int completed;
  final int point;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFDECC5), Color(0xFFFFFDF9)],
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        _SummaryItem(label: 'Program', value: '$total'),
        _SummaryItem(label: 'Aktif', value: '$active'),
        _SummaryItem(label: 'Selesai', value: '$completed'),
        _SummaryItem(
          label: 'Poin Didapat',
          value: NumberFormat.decimalPattern('id_ID').format(point),
        ),
      ],
    ),
  );
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.primaryColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 8),
        ),
      ],
    ),
  );
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.selected, required this.onChanged});
  final LoyaltyProgramStatus? selected;
  final ValueChanged<LoyaltyProgramStatus?> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        _chip('Semua', null),
        _chip('Berjalan', LoyaltyProgramStatus.active),
        _chip('Selesai', LoyaltyProgramStatus.completed),
        _chip('Dihentikan', LoyaltyProgramStatus.cancelled),
      ],
    ),
  );

  Widget _chip(String label, LoyaltyProgramStatus? status) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(
      label: Text(label),
      selected: selected == status,
      onSelected: (_) => onChanged(status),
      selectedColor: const Color(0xFFFEF2F2),
      side: BorderSide(
        color: selected == status
            ? const Color(0xFFFCA5A5)
            : const Color(0xFFE2E8F0),
      ),
      labelStyle: TextStyle(
        color: selected == status
            ? AppColors.primaryColor
            : const Color(0xFF64748B),
        fontSize: 9,
        fontWeight: FontWeight.w600,
      ),
      visualDensity: VisualDensity.compact,
    ),
  );
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({
    required this.item,
    required this.showCompany,
    required this.onTap,
  });
  final LoyaltyProgramHistoryItem item;
  final bool showCompany;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration,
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
                      Text(item.programCode, style: _eyebrow),
                      const SizedBox(height: 3),
                      Text(
                        item.programName,
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 12,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(status: item.status),
              ],
            ),
            if (showCompany) ...[
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(
                    Icons.store_outlined,
                    size: 14,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${item.bcName} • ${item.branchCity}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_date(item.startAt)} – ${_date(item.endAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 9,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${item.progressPercentage.toStringAsFixed(item.progressPercentage % 1 == 0 ? 0 : 1)}%',
                  style: const TextStyle(
                    color: AppColors.primaryColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (item.progressPercentage / 100).clamp(0, 1),
                minHeight: 7,
                backgroundColor: const Color(0xFFF1F5F9),
                color: item.status == LoyaltyProgramStatus.cancelled
                    ? const Color(0xFF94A3B8)
                    : AppColors.primaryColor,
              ),
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                _Metric(
                  label: 'Poin didapat',
                  value: NumberFormat.decimalPattern(
                    'id_ID',
                  ).format(item.earnedPoint),
                ),
                _Metric(label: 'Invoice', value: '${item.invoiceCount}'),
                const Spacer(),
                const Text(
                  'Lihat Detail',
                  style: TextStyle(
                    color: AppColors.primaryColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: AppColors.primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 8),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final LoyaltyProgramStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (status) {
      LoyaltyProgramStatus.active => (
        'Berjalan',
        const Color(0xFF15803D),
        const Color(0xFFDCFCE7),
      ),
      LoyaltyProgramStatus.completed => (
        'Selesai',
        const Color(0xFF1D4ED8),
        const Color(0xFFDBEAFE),
      ),
      LoyaltyProgramStatus.cancelled => (
        'Dihentikan',
        const Color(0xFF64748B),
        const Color(0xFFF1F5F9),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.scope});
  final CustomerContext scope;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('loyalty-program-empty-state'),
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.fromLTRB(24, 34, 24, 36),
    decoration: _cardDecoration,
    child: Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF1F2),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.card_giftcard_rounded,
            color: AppColors.primaryColor,
            size: 34,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Belum Pernah Mengikuti Program',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '${scope.displayName} belum memiliki riwayat program loyalty. Program yang diikuti nanti akan muncul di halaman ini lengkap dengan progres dan reward-nya.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 10,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}

class _FilteredEmptyView extends StatelessWidget {
  const _FilteredEmptyView();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 40),
    child: Center(
      child: Text(
        'Tidak ada program untuk status ini.',
        style: TextStyle(color: Color(0xFF64748B), fontSize: 10),
      ),
    ),
  );
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();
  @override
  Widget build(BuildContext context) =>
      const Center(child: AppPageLoading(label: 'Memuat riwayat poin'));
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off_rounded, color: Color(0xFF94A3B8)),
        const SizedBox(height: 8),
        const Text('Riwayat program belum dapat dimuat.'),
        TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
      ],
    ),
  );
}

String _date(DateTime value) => DateFormat('dd MMM yyyy').format(value);

const _eyebrow = TextStyle(
  color: Color(0xFF94A3B8),
  fontSize: 8,
  fontWeight: FontWeight.w700,
  letterSpacing: .35,
);

const _cardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(16)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFF1F5F9))),
  boxShadow: [
    BoxShadow(color: Color(0x100F172A), blurRadius: 14, offset: Offset(0, 4)),
  ],
);
