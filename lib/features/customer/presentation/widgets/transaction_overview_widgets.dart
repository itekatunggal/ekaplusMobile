import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:flutter/material.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:shimmer/shimmer.dart';

Future<Set<int>?> showTransactionBranchPicker(
  BuildContext context, {
  required Map<int, String> branches,
  required Set<int> selected,
}) => showModalBottomSheet<Set<int>>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) =>
      _BranchPickerSheet(branches: Map.of(branches), selected: selected),
);

class _BranchPickerSheet extends StatefulWidget {
  const _BranchPickerSheet({required this.branches, required this.selected});

  final Map<int, String> branches;
  final Set<int> selected;

  @override
  State<_BranchPickerSheet> createState() => _BranchPickerSheetState();
}

class _BranchPickerSheetState extends State<_BranchPickerSheet> {
  late final _selected = {...widget.selected};
  late final _branches = widget.branches.entries.toList()
    ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final visible = _branches
        .where((branch) => branch.value.toLowerCase().contains(_query))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: SizedBox(
          height: 510,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pilih Cabang',
                      style: _textStyle(19, FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                style: _textStyle(13, FontWeight.w500),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari cabang',
                  hintStyle: _textStyle(
                    13,
                    FontWeight.w400,
                    const Color(0xFF64748B),
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: const Color(0xFFF6F7F9),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    if (_selected.isNotEmpty) ...[
                      SelectedBranchChips(
                        branches: widget.branches,
                        selected: _selected,
                        onRemove: (id) => setState(() => _selected.remove(id)),
                      ),
                      const SizedBox(height: 8),
                    ],
                    _BranchOption(
                      label: 'Semua Cabang',
                      selected: _selected.isEmpty,
                      showStoreIcon: false,
                      onTap: () => setState(_selected.clear),
                    ),
                    if (visible.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          _branches.isEmpty
                              ? 'Belum ada cabang tersedia.'
                              : 'Cabang tidak ditemukan.',
                          textAlign: TextAlign.center,
                          style: _textStyle(
                            12,
                            FontWeight.w500,
                            const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    for (final branch in visible)
                      _BranchOption(
                        label: branch.value,
                        selected: _selected.contains(branch.key),
                        onTap: () => setState(() {
                          if (!_selected.remove(branch.key)) {
                            _selected.add(branch.key);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.pop(context, _selected),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: _textStyle(14, FontWeight.w600),
                ),
                child: const Text('Terapkan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BranchOption extends StatelessWidget {
  const _BranchOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.showStoreIcon = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showStoreIcon;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryColor : const Color(0xFF64748B);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? const Color(0xFFF1C9CA) : const Color(0xFFE8EBEF),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          shape: shape,
          color: selected ? const Color(0xFFFFF3F3) : Colors.white,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    showStoreIcon
                        ? Icons.storefront_outlined
                        : Icons.store_mall_directory_outlined,
                    color: color,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(label, style: _textStyle(13, FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.add_circle_outline_rounded,
                    color: color,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SelectedBranchChips extends StatelessWidget {
  const SelectedBranchChips({
    super.key,
    required this.branches,
    required this.selected,
    required this.onRemove,
  });

  final Map<int, String> branches;
  final Set<int> selected;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      for (final id in selected)
        InputChip(
          label: Text(
            branches[id] ?? 'Cabang $id',
            overflow: TextOverflow.ellipsis,
          ),
          labelStyle: _textStyle(11, FontWeight.w600, AppColors.primaryColor),
          backgroundColor: const Color(0xFFFFF3F3),
          side: const BorderSide(color: Color(0xFFF1C9CA)),
          shape: const StadiumBorder(),
          deleteIcon: const Icon(Icons.close_rounded, size: 15),
          deleteIconColor: AppColors.primaryColor,
          deleteButtonTooltipMessage: 'Hapus ${branches[id] ?? 'Cabang $id'}',
          onDeleted: () => onRemove(id),
        ),
    ],
  );
}

class CustomerTransactionsLoading extends StatelessWidget {
  const CustomerTransactionsLoading({
    super.key,
    required this.label,
    this.invoice = false,
  });

  final String label;
  final bool invoice;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: Shimmer.fromColors(
        baseColor: const Color(0xFFE2E6EC),
        highlightColor: const Color(0xFFF1F3F6),
        enabled: !MediaQuery.disableAnimationsOf(context),
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            const AppSkeletonCard(height: 66),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (_, constraints) => AppSkeletonCard(
                height: invoice
                    ? (constraints.maxWidth / 2.35).clamp(128.0, 150.0)
                    : (constraints.maxWidth / 3).clamp(104.0, 120.0),
              ),
            ),
            const SizedBox(height: 16),
            if (invoice)
              const _FilterPlaceholder()
            else
              const Row(
                children: [
                  Expanded(child: _FilterPlaceholder()),
                  SizedBox(width: 10),
                  Expanded(child: _FilterPlaceholder()),
                ],
              ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: _OrderPlaceholder(width: 96, height: 14),
            ),
            const SizedBox(height: 8),
            for (var index = 0; index < 4; index++) ...[
              AppSkeletonCard(height: invoice ? 66 : 84),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    ),
  );
}

class _FilterPlaceholder extends StatelessWidget {
  const _FilterPlaceholder();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _OrderPlaceholder(width: 42, height: 10),
      SizedBox(height: 6),
      _OrderPlaceholder(height: 38, radius: 20),
    ],
  );
}

class _OrderPlaceholder extends StatelessWidget {
  const _OrderPlaceholder({
    required this.height,
    this.width = double.infinity,
    this.radius = 12,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

TextStyle _textStyle(
  double size,
  FontWeight weight, [
  Color color = const Color(0xFF1E293B),
]) => TextStyle(
  fontFamily: AppFonts.primaryFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
);

class TransactionFilterValue extends StatelessWidget {
  const TransactionFilterValue({
    super.key,
    required this.value,
    this.overflowValue,
    required this.style,
  });

  final String value;
  final String? overflowValue;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      var label = value;
      if (overflowValue != null) {
        final painter = TextPainter(
          text: TextSpan(text: value, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
          ellipsis: '?',
        )..layout(maxWidth: constraints.maxWidth);
        if (painter.didExceedMaxLines) {
          label = overflowValue!;
        }
        painter.dispose();
      }
      return Text(
        label,
        semanticsLabel: value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    },
  );
}

Future<String?> showTransactionStatusPicker(
  BuildContext context, {
  required String title,
  required List<String> values,
  required String? selected,
  required String Function(String value) label,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
          Text(title, style: _textStyle(15, FontWeight.w700)),
          const SizedBox(height: 10),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: values.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (_, index) {
                final value = values[index];
                final active = value == selected;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  minVerticalPadding: 10,
                  title: Text(
                    label(value),
                    style: _textStyle(
                      11.5,
                      active ? FontWeight.w700 : FontWeight.w500,
                      active ? AppColors.primaryColor : const Color(0xFF334155),
                    ),
                  ),
                  trailing: active
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primaryColor,
                          size: 20,
                        )
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(value),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class TransactionFilterField extends StatelessWidget {
  const TransactionFilterField({
    super.key,
    required this.label,
    required this.value,
    this.overflowValue,
    required this.onTap,
  });

  final String label;
  final String value;
  final String? overflowValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final valueStyle = _textStyle(10, FontWeight.w600, AppColors.primaryColor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(label, style: _textStyle(9, FontWeight.w700)),
        ),
        const SizedBox(height: 6),
        Material(
          color: const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 38,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TransactionFilterValue(
                        value: value,
                        overflowValue: overflowValue,
                        style: valueStyle,
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryColor,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
