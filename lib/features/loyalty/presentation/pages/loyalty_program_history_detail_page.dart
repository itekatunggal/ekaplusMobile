import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_program_history.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class LoyaltyProgramHistoryDetailPage extends StatelessWidget {
  const LoyaltyProgramHistoryDetailPage({super.key, required this.item});

  final LoyaltyProgramHistoryItem item;

  @override
  Widget build(BuildContext context) => CustomHeaderScaffold(
    title: 'Detail Program Loyalty',
    subtitle: item.programCode,
    showBackButton: true,
    body: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 30),
      children: [
        _HeroCard(item: item),
        const SizedBox(height: 12),
        _Section(
          title: 'INFORMASI PROGRAM',
          children: [
            Text(item.description, style: _bodyStyle),
            const SizedBox(height: 12),
            _InfoRow(
              label: 'Periode',
              value: '${_date(item.startAt)} – ${_date(item.endAt)}',
            ),
            _InfoRow(label: 'Mulai mengikuti', value: _dateTime(item.joinedAt)),
            if (item.completedAt != null)
              _InfoRow(
                label: 'Target tercapai',
                value: _dateTime(item.completedAt!),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _Section(
          title: 'CUSTOMER & CABANG',
          children: [
            _InfoRow(label: 'Grup perusahaan', value: item.gpName),
            _InfoRow(label: 'Perusahaan', value: item.gcName),
            _InfoRow(
              label: 'BC Customer',
              value: '${item.bcName} (${item.bcCode})',
            ),
            _InfoRow(
              label: 'Cabang Ekatunggal',
              value: '${item.branchName}, ${item.branchCity}',
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Section(
          title: 'REALISASI PROGRAM',
          children: [
            _ValueGrid(
              values: [
                ('Invoice', '${item.invoiceCount}'),
                ('Invoice lunas', '${item.paidInvoiceCount}'),
                ('Nilai pembelian', _rupiah(item.purchaseAmount)),
                ('Nilai eligible', _rupiah(item.eligibleAmount)),
                ('Retur', _rupiah(item.returnedAmount)),
                (
                  'Aktivitas terakhir',
                  item.lastActivityAt == null
                      ? '-'
                      : _date(item.lastActivityAt!),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Section(
          title: 'POIN & REWARD',
          children: [
            _ValueGrid(
              values: [
                ('Poin didapat', _number(item.earnedPoint)),
                ('Poin pending', _number(item.pendingPoint)),
                ('Poin kedaluwarsa', _number(item.expiredPoint)),
                ('Status reward', _rewardStatus(item.rewardStatus)),
              ],
            ),
            const Divider(height: 22),
            Text(item.rewardName, style: _titleStyle),
          ],
        ),
        if (item.productCategories.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Section(
            title: 'KATEGORI PRODUK',
            children: item.productCategories
                .map(
                  (category) => _ListRow(
                    title: category.name,
                    subtitle: '${_number(category.quantity)} ${category.unit}',
                    trailing: _rupiah(category.eligibleAmount),
                  ),
                )
                .toList(),
          ),
        ],
        if (item.milestones.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Section(
            title: 'MILESTONE',
            children: item.milestones
                .map(
                  (milestone) => _ListRow(
                    icon: milestone.achieved
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    iconColor: milestone.achieved
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF94A3B8),
                    title: milestone.name,
                    subtitle: milestone.achievedAt == null
                        ? 'Belum tercapai'
                        : 'Tercapai ${_date(milestone.achievedAt!)}',
                    trailing:
                        '${milestone.targetPercentage.toStringAsFixed(0)}%',
                  ),
                )
                .toList(),
          ),
        ],
        if (item.timeline.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Section(
            title: 'RIWAYAT AKTIVITAS',
            children: item.timeline
                .map(
                  (event) => _ListRow(
                    icon: Icons.history_rounded,
                    title: event.title,
                    subtitle:
                        '${event.description}\n${_dateTime(event.occurredAt)}',
                  ),
                )
                .toList(),
          ),
        ],
        if (item.terms.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Section(
            title: 'SYARAT & KETENTUAN',
            children: List.generate(
              item.terms.length,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${index + 1}.', style: _bodyStyle),
                    const SizedBox(width: 7),
                    Expanded(child: Text(item.terms[index], style: _bodyStyle)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.item});
  final LoyaltyProgramHistoryItem item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF8E1720), Color(0xFFBF3038)],
      ),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x260F172A),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.programCode,
          style: const TextStyle(
            color: Color(0xFFFECACA),
            fontSize: 8,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          item.programName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item.shortDescription,
          style: const TextStyle(
            color: Color(0xFFFEE2E2),
            fontSize: 10,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              '${item.progressPercentage.toStringAsFixed(item.progressPercentage % 1 == 0 ? 0 : 1)}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'progres target',
              style: TextStyle(color: Color(0xFFFECACA), fontSize: 9),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: (item.progressPercentage / 100).clamp(0, 1),
            minHeight: 8,
            backgroundColor: Colors.white24,
            color: const Color(0xFFFDD100),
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
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.all(Radius.circular(16)),
      border: Border.fromBorderSide(BorderSide(color: Color(0xFFF1F5F9))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: .4,
          ),
        ),
        const SizedBox(height: 11),
        ...children,
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ValueGrid extends StatelessWidget {
  const _ValueGrid({required this.values});
  final List<(String, String)> values;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: values
        .map(
          (value) => Container(
            width: (MediaQuery.sizeOf(context).width - 60) / 2,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value.$1,
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 8),
                ),
                const SizedBox(height: 3),
                Text(
                  value.$2,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF1E293B),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        )
        .toList(),
  );
}

class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.title,
    required this.subtitle,
    this.trailing,
    this.icon,
    this.iconColor,
  });
  final String title;
  final String subtitle;
  final String? trailing;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: iconColor ?? AppColors.primaryColor),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _titleStyle),
              Text(subtitle, style: _bodyStyle),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Text(trailing!, style: _titleStyle),
        ],
      ],
    ),
  );
}

String _date(DateTime value) => DateFormat('dd MMM yyyy').format(value);
String _dateTime(DateTime value) =>
    DateFormat('dd MMM yyyy, HH:mm').format(value);
String _rupiah(num value) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
).format(value);
String _number(num value) => NumberFormat.decimalPattern('id_ID').format(value);
String _rewardStatus(String value) => switch (value) {
  'credited' => 'Poin dikreditkan',
  'delivered' => 'Sudah diterima',
  'in_progress' => 'Sedang berjalan',
  'not_earned' => 'Tidak diperoleh',
  _ => value,
};

const _titleStyle = TextStyle(
  color: Color(0xFF334155),
  fontSize: 10,
  fontWeight: FontWeight.w700,
);
const _bodyStyle = TextStyle(
  color: Color(0xFF64748B),
  fontSize: 9.5,
  height: 1.45,
);
