import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/config/feature_flags.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

Future<void> showCompanyPickerDialog(
  BuildContext context, {
  bool branchesOnly = false,
}) async {
  final cubit = context.read<ActiveCompanyCubit>();
  final state = cubit.state;
  if (state is! ActiveCompanyReady) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => CompanyPickerSheet(
      contexts: branchesOnly
          ? state.availableContexts.where((item) => item.isBranch).toList()
          : state.availableContexts,
      activeContext: state.activeContext,
      isDemo: state.isDemo,
      branchesOnly: branchesOnly,
      onSelectContext: (selected) async {
        final changed = await cubit.setActiveContext(selected);
        if (sheetContext.mounted) Navigator.of(sheetContext).pop();
        if (!context.mounted) return;
        AppSnackbar.show(
          context,
          message: changed
              ? '${selected.displayName} menjadi customer aktif'
              : 'Customer tidak tersedia untuk akun ini',
          type: changed ? AppSnackbarType.success : AppSnackbarType.error,
        );
      },
      onAddCompany:
          !branchesOnly &&
              FeatureFlags.allowCompanyRegistration &&
              !state.isDemo
          ? () {
              Navigator.of(sheetContext).pop();
              context.pushNamed('companySelection');
            }
          : null,
    ),
  );
}

class CompanyPickerSheet extends StatefulWidget {
  const CompanyPickerSheet({
    super.key,
    required this.contexts,
    required this.activeContext,
    required this.onSelectContext,
    required this.isDemo,
    this.branchesOnly = false,
    this.onAddCompany,
  });

  final List<CustomerContext> contexts;
  final CustomerContext? activeContext;
  final ValueChanged<CustomerContext> onSelectContext;
  final bool isDemo;
  final bool branchesOnly;
  final VoidCallback? onAddCompany;

  @override
  State<CompanyPickerSheet> createState() => _CompanyPickerSheetState();
}

class _CompanyPickerSheetState extends State<CompanyPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final visible = _visibleContexts();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.sizeOf(context).height * .82,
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
            Text(
              widget.branchesOnly ? 'Pilih Cabang' : 'Pilih Customer',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              widget.branchesOnly
                  ? 'Pilih cabang untuk melihat EkaPoint.'
                  : 'Pilih grup, perusahaan, atau cabang',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
            if (widget.isDemo) ...[
              const SizedBox(height: 8),
              const _DemoBadge(),
            ],
            if (widget.contexts.length > 6) ...[
              const SizedBox(height: 14),
              TextField(
                onChanged: (value) => setState(() => _query = value.trim()),
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  constraints: const BoxConstraints(maxHeight: 42),
                  hintText: widget.branchesOnly
                      ? 'Cari cabang'
                      : 'Cari grup atau nama perusahaan',
                  hintStyle: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 38,
                    minHeight: 38,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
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
            const SizedBox(height: 12),
            Flexible(
              child: visible.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Customer tidak ditemukan.'),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: visible
                          .map(
                            (item) => _ContextRow(
                              contextItem: item,
                              selected:
                                  widget.activeContext?.identity ==
                                  item.identity,
                              onTap: () => widget.onSelectContext(item),
                            ),
                          )
                          .toList(growable: false),
                    ),
            ),
            if (widget.onAddCompany != null) ...[
              const Divider(height: 18),
              TextButton.icon(
                onPressed: widget.onAddCompany,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Tambahkan Perusahaan Lainnya'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<CustomerContext> _visibleContexts() {
    final query = _query.toLowerCase();
    if (query.isEmpty) return widget.contexts;
    final direct = widget.contexts.where((item) {
      return item.displayName.toLowerCase().contains(query) ||
          (item.branchCity ?? '').toLowerCase().contains(query) ||
          (item.branchName ?? '').toLowerCase().contains(query);
    }).toList();
    final identities = direct.map((item) => item.identity).toSet();
    for (final item in direct) {
      if (item.parentGpid != null) identities.add('gpid:${item.parentGpid}');
      if (item.parentGcid != null) identities.add('gcid:${item.parentGcid}');
    }
    return widget.contexts
        .where((item) => identities.contains(item.identity))
        .toList(growable: false);
  }
}

class _ContextRow extends StatelessWidget {
  const _ContextRow({
    required this.contextItem,
    required this.selected,
    required this.onTap,
  });
  final CustomerContext contextItem;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final indent = switch (contextItem.refType) {
      CustomerScopeType.gcid => 18.0,
      CustomerScopeType.bcid => 36.0,
      _ => 0.0,
    };
    final icon = switch (contextItem.refType) {
      CustomerScopeType.nbid ||
      CustomerScopeType.gpid => Icons.account_tree_outlined,
      CustomerScopeType.gcid => Icons.apartment_outlined,
      CustomerScopeType.bcid => Icons.store_outlined,
    };
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: selected
              ? BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                )
              : null,
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected
                    ? AppColors.primaryColor
                    : const Color(0xFF64748B),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contextItem.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      contextItem.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 9.5,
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
                color: selected
                    ? AppColors.primaryColor
                    : const Color(0xFFCBD5E1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFBEB),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFFDE68A)),
    ),
    child: const Text(
      'Data simulasi',
      style: TextStyle(
        color: Color(0xFFD97706),
        fontSize: 9,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
