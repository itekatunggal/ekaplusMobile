import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

Future<CustomerContext?> showLoyaltyScopePicker(
  BuildContext context, {
  required List<CustomerContext> contexts,
  required EkapoinRepository repository,
}) {
  return showModalBottomSheet<CustomerContext>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        LoyaltyScopePickerSheet(contexts: contexts, repository: repository),
  );
}

class LoyaltyScopePickerSheet extends StatefulWidget {
  const LoyaltyScopePickerSheet({
    super.key,
    required this.contexts,
    required this.repository,
  });

  final List<CustomerContext> contexts;
  final EkapoinRepository repository;

  @override
  State<LoyaltyScopePickerSheet> createState() =>
      _LoyaltyScopePickerSheetState();
}

class _LoyaltyScopePickerSheetState extends State<LoyaltyScopePickerSheet> {
  final _expanded = <String>{};
  Map<String, int> _points = const {};
  String _query = '';
  bool _loadingPoints = true;

  @override
  void initState() {
    super.initState();
    _expanded.addAll(
      widget.contexts
          .where((item) => !item.isBranch)
          .map((item) => item.identity),
    );
    _loadPoints();
  }

  Future<void> _loadPoints() async {
    final branches = widget.contexts
        .where((item) => item.isBranch)
        .toList(growable: false);
    final branchPoints = <int, int>{};
    await Future.wait(
      branches.map((branch) async {
        try {
          final snapshot = await widget.repository.getSnapshot(branch);
          branchPoints[branch.bcid ?? branch.refId] =
              snapshot.balance.availablePoint;
        } catch (_) {
          // Satu cabang yang gagal tidak menghalangi scope lainnya.
        }
      }),
    );
    if (!mounted) return;

    final points = <String, int>{};
    for (final item in widget.contexts) {
      if (item.isBranch) {
        final point = branchPoints[item.bcid ?? item.refId];
        if (point != null) points[item.identity] = point;
        continue;
      }
      final descendants = item.descendantBcids
          .where(branchPoints.containsKey)
          .toList(growable: false);
      if (descendants.isNotEmpty) {
        points[item.identity] = descendants.fold<int>(
          0,
          (total, bcid) => total + branchPoints[bcid]!,
        );
      }
    }
    setState(() {
      _points = points;
      _loadingPoints = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleContexts();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lihat Rincian Poin',
                        style: TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Pilih grup, perusahaan, atau cabang untuk melihat rincian poin.',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: const Color(0xFF64748B),
                    minimumSize: const Size(34, 34),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: InputDecoration(
                hintText: 'Cari perusahaan atau cabang...',
                hintStyle: const TextStyle(fontSize: 10),
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFDCE3EC)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFDCE3EC)),
                ),
              ),
            ),
            const SizedBox(height: 13),
            Flexible(
              child: visible.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text('Perusahaan atau cabang tidak ditemukan.'),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: _buildHierarchy(visible),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildHierarchy(Set<String> visible) {
    final gps = widget.contexts
        .where((item) => item.refType == CustomerScopeType.gpid)
        .where((item) => visible.contains(item.identity))
        .toList(growable: false);
    final claimedGpids = gps.map((item) => item.gpid ?? item.refId).toSet();
    final orphanCompanies = widget.contexts
        .where((item) => item.refType == CustomerScopeType.gcid)
        .where((item) => !claimedGpids.contains(item.gpid ?? item.parentGpid))
        .where((item) => visible.contains(item.identity))
        .toList(growable: false);
    final claimedGcids = widget.contexts
        .where((item) => item.refType == CustomerScopeType.gcid)
        .map((item) => item.gcid ?? item.refId)
        .toSet();
    final orphanBranches = widget.contexts
        .where((item) => item.refType == CustomerScopeType.bcid)
        .where((item) => !claimedGcids.contains(item.gcid ?? item.parentGcid))
        .where((item) => visible.contains(item.identity))
        .toList(growable: false);

    return [
      for (final gp in gps) ...[
        _GroupCard(
          item: gp,
          point: _points[gp.identity],
          loadingPoint: _loadingPoints,
          expanded: _isExpanded(gp),
          onSelect: () => _select(gp),
          onToggle: () => _toggle(gp),
          children: _companiesFor(gp, visible),
        ),
        const SizedBox(height: 9),
      ],
      for (final gc in orphanCompanies) ...[
        _CompanyCard(
          item: gc,
          point: _points[gc.identity],
          loadingPoint: _loadingPoints,
          expanded: _isExpanded(gc),
          onSelect: () => _select(gc),
          onToggle: () => _toggle(gc),
          children: _branchesFor(gc, visible),
        ),
        const SizedBox(height: 9),
      ],
      for (final bc in orphanBranches) ...[
        _ScopeRow(
          item: bc,
          point: _points[bc.identity],
          loadingPoint: _loadingPoints,
          onSelect: () => _select(bc),
        ),
        const SizedBox(height: 7),
      ],
    ];
  }

  List<Widget> _companiesFor(CustomerContext gp, Set<String> visible) {
    final gpid = gp.gpid ?? gp.refId;
    return widget.contexts
        .where((item) => item.refType == CustomerScopeType.gcid)
        .where((item) => (item.gpid ?? item.parentGpid) == gpid)
        .where((item) => visible.contains(item.identity))
        .map(
          (gc) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _CompanyCard(
              item: gc,
              point: _points[gc.identity],
              loadingPoint: _loadingPoints,
              expanded: _isExpanded(gc),
              onSelect: () => _select(gc),
              onToggle: () => _toggle(gc),
              children: _branchesFor(gc, visible),
            ),
          ),
        )
        .toList(growable: false);
  }

  List<Widget> _branchesFor(CustomerContext gc, Set<String> visible) {
    final gcid = gc.gcid ?? gc.refId;
    return widget.contexts
        .where((item) => item.refType == CustomerScopeType.bcid)
        .where((item) => (item.gcid ?? item.parentGcid) == gcid)
        .where((item) => visible.contains(item.identity))
        .map(
          (bc) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ScopeRow(
              item: bc,
              point: _points[bc.identity],
              loadingPoint: _loadingPoints,
              onSelect: () => _select(bc),
            ),
          ),
        )
        .toList(growable: false);
  }

  Set<String> _visibleContexts() {
    final query = _query.toLowerCase();
    if (query.isEmpty) {
      return widget.contexts.map((item) => item.identity).toSet();
    }
    final visible = <String>{};
    for (final item in widget.contexts) {
      final matches =
          item.displayName.toLowerCase().contains(query) ||
          (item.branchName ?? '').toLowerCase().contains(query) ||
          (item.branchCity ?? '').toLowerCase().contains(query);
      if (!matches) continue;
      visible.add(item.identity);
      if (item.gpid != null || item.parentGpid != null) {
        visible.add('gpid:${item.gpid ?? item.parentGpid}');
      }
      if (item.gcid != null || item.parentGcid != null) {
        visible.add('gcid:${item.gcid ?? item.parentGcid}');
      }
      if (!item.isBranch) {
        for (final child in widget.contexts) {
          if (item.descendantBcids.contains(child.bcid)) {
            visible.add(child.identity);
            if (child.gcid != null) visible.add('gcid:${child.gcid}');
          }
        }
      }
    }
    return visible;
  }

  bool _isExpanded(CustomerContext item) =>
      _query.isNotEmpty || _expanded.contains(item.identity);

  void _toggle(CustomerContext item) => setState(() {
    if (!_expanded.add(item.identity)) _expanded.remove(item.identity);
  });

  void _select(CustomerContext item) => Navigator.of(context).pop(item);
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.item,
    required this.point,
    required this.loadingPoint,
    required this.expanded,
    required this.onSelect,
    required this.onToggle,
    required this.children,
  });

  final CustomerContext item;
  final int? point;
  final bool loadingPoint;
  final bool expanded;
  final VoidCallback onSelect;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _ScopeRow(
        item: item,
        point: point,
        loadingPoint: loadingPoint,
        expanded: expanded,
        onSelect: onSelect,
        onToggle: children.isEmpty ? null : onToggle,
      ),
      if (expanded && children.isNotEmpty)
        _HierarchyChildren(children: children),
    ],
  );
}

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({
    required this.item,
    required this.point,
    required this.loadingPoint,
    required this.expanded,
    required this.onSelect,
    required this.onToggle,
    required this.children,
  });

  final CustomerContext item;
  final int? point;
  final bool loadingPoint;
  final bool expanded;
  final VoidCallback onSelect;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _ScopeRow(
        item: item,
        point: point,
        loadingPoint: loadingPoint,
        expanded: expanded,
        onSelect: onSelect,
        onToggle: children.isEmpty ? null : onToggle,
      ),
      if (expanded && children.isNotEmpty)
        _HierarchyChildren(children: children),
    ],
  );
}

class _HierarchyChildren extends StatelessWidget {
  const _HierarchyChildren({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned(
        left: 12,
        top: 0,
        bottom: 12,
        child: SizedBox(
          width: 1.5,
          child: ColoredBox(color: Color(0xFFE2E8F0)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(25, 9, 0, 0),
        child: Column(children: children),
      ),
    ],
  );
}

class _ScopeRow extends StatelessWidget {
  const _ScopeRow({
    required this.item,
    required this.point,
    required this.loadingPoint,
    required this.onSelect,
    this.expanded,
    this.onToggle,
  });

  final CustomerContext item;
  final int? point;
  final bool loadingPoint;
  final bool? expanded;
  final VoidCallback onSelect;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelect,
        child: Container(
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D0F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _iconBackground(item.refType),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _typeIcon(item.refType),
                  size: 18,
                  color: _iconColor(item.refType),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _title(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF25324A),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _subtitle(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 8.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _PointBadge(point: point, loading: loadingPoint),
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF94A3B8),
                size: 18,
              ),
              if (onToggle != null) ...[
                Container(width: 1, height: 48, color: const Color(0xFFE8EDF3)),
                IconButton(
                  tooltip: expanded == true ? 'Tutup' : 'Buka',
                  onPressed: onToggle,
                  icon: Icon(
                    expanded == true
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 19,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PointBadge extends StatelessWidget {
  const _PointBadge({required this.point, required this.loading});

  final int? point;
  final bool loading;

  @override
  Widget build(BuildContext context) => Container(
    width: 57,
    height: 47,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF1CE), Color(0xFFFFFBF0)],
      ),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFF6D99B)),
    ),
    child: loading
        ? const SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: Color(0xFFC18A24),
            ),
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                point == null
                    ? '-'
                    : NumberFormat.decimalPattern('id_ID').format(point),
                maxLines: 1,
                style: const TextStyle(
                  color: Color(0xFF815717),
                  fontSize: 14,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Poin',
                style: TextStyle(
                  color: Color(0xFFD1A451),
                  fontSize: 7,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
  );
}

String _title(CustomerContext item) {
  if (!item.isBranch) return item.displayName;
  final city = (item.branchCity ?? '').trim();
  if (city.isNotEmpty) return city;
  final branch = (item.branchName ?? '').trim();
  return branch.isNotEmpty ? branch : item.displayName;
}

String _subtitle(CustomerContext item) => switch (item.refType) {
  CustomerScopeType.gpid => 'Seluruh grup · ${item.companyCount} perusahaan',
  CustomerScopeType.gcid => '${item.branchCount} cabang · Seluruh perusahaan',
  CustomerScopeType.bcid => 'Cabang perusahaan',
};

IconData _typeIcon(CustomerScopeType type) => switch (type) {
  CustomerScopeType.gpid => Icons.account_tree_outlined,
  CustomerScopeType.gcid => Icons.apartment_outlined,
  CustomerScopeType.bcid => Icons.location_on_outlined,
};

Color _iconColor(CustomerScopeType type) => switch (type) {
  CustomerScopeType.gpid => AppColors.primaryColor,
  CustomerScopeType.gcid => const Color(0xFFD43D45),
  CustomerScopeType.bcid => const Color(0xFF7183A1),
};

Color _iconBackground(CustomerScopeType type) => switch (type) {
  CustomerScopeType.gpid => const Color(0xFFFFEBED),
  CustomerScopeType.gcid => const Color(0xFFFFF0F1),
  CustomerScopeType.bcid => const Color(0xFFF1F5F9),
};
