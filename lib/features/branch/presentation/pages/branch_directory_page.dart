import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/features/branch/domain/entities/branch.dart';
import 'package:ekaplus_ekatunggal/features/branch/presentation/cubit/selected_branch_cubit.dart';
import 'package:ekaplus_ekatunggal/features/branch/presentation/cubit/selected_branch_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class BranchDirectoryPage extends StatefulWidget {
  const BranchDirectoryPage({super.key});

  @override
  State<BranchDirectoryPage> createState() => _BranchDirectoryPageState();
}

class _BranchDirectoryPageState extends State<BranchDirectoryPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Branch> _filtered(List<Branch> branches) {
    final query = _query.trim().toLowerCase();
    return branches
        .where((branch) {
          final searchable = [
            branch.branchName,
            branch.alias ?? '',
            branch.city ?? '',
            branch.area ?? '',
            branch.address ?? '',
            branch.phone ?? '',
          ].join(' ').toLowerCase();
          return query.isEmpty || searchable.contains(query);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return CustomHeaderScaffold(
      title: 'Daftar Cabang Ekatunggal',
      showBackButton: false,
      backgroundColor: const Color(0xFFF6F7F9),
      body: BlocBuilder<SelectedBranchCubit, SelectedBranchState>(
        builder: (context, state) {
          final rows = _filtered(state.branches);
          return AppRefresh(
            onRefresh: () =>
                context.read<SelectedBranchCubit>().load(force: true),
            child: CustomScrollView(
              key: const PageStorageKey('branch-directory-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _BranchSearch(
                    controller: _searchController,
                    onSearch: (value) => setState(() => _query = value),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                if (state.branches.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '${rows.length} cabang ditemukan',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ),
                if (state.status == SelectedBranchStatus.loading &&
                    state.branches.isEmpty)
                  const SliverToBoxAdapter(child: _BranchLoading())
                else if (state.status == SelectedBranchStatus.error &&
                    state.branches.isEmpty)
                  SliverToBoxAdapter(
                    child: _BranchStateView(
                      icon: Icons.cloud_off_rounded,
                      title: 'Cabang belum dapat dimuat',
                      message: state.message ?? 'Silakan coba kembali.',
                      onRetry: () =>
                          context.read<SelectedBranchCubit>().load(force: true),
                    ),
                  )
                else if (state.branches.isEmpty)
                  const SliverToBoxAdapter(
                    child: _BranchStateView(
                      icon: Icons.store_mall_directory_outlined,
                      title: 'Belum ada cabang',
                      message: 'Data cabang aktif belum tersedia.',
                    ),
                  )
                else if (rows.isEmpty)
                  const SliverToBoxAdapter(
                    child: _BranchStateView(
                      icon: Icons.search_off_rounded,
                      title: 'Cabang tidak ditemukan',
                      message: 'Coba gunakan kata kunci lain.',
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final branch = rows[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _BranchCard(
                          branch: branch,
                          onDetail: () => context.pushNamed(
                            'branch-detail',
                            pathParameters: {'branchId': '${branch.id}'},
                            extra: branch,
                          ),
                        ),
                      );
                    },
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BranchSearch extends StatelessWidget {
  const _BranchSearch({
    required this.controller,
    required this.onSearch,
    required this.onClear,
  });
  final TextEditingController controller;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    // decoration: _surfaceDecoration,
    child: CustomHeaderSearchField(
      controller: controller,
      hintText: 'Cari nama cabang, kota, atau alamat',
      onChanged: onSearch,
      onClear: onClear,
    ),
  );
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch, required this.onDetail});
  final Branch branch;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final alias = (branch.alias ?? '').trim();
    final title = alias.isEmpty ? branch.branchName : alias;
    final subtitle = alias.isEmpty ? null : branch.branchName;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDetail,
        borderRadius: BorderRadius.circular(11),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 7),
          decoration: _branchCardDecoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 26,
                    child: Icon(
                      Icons.apartment_outlined,
                      color: AppColors.primaryColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF111827),
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
              const SizedBox(height: 5),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(9, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE8EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat Detail',
                        style: TextStyle(
                          color: AppColors.primaryColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primaryColor,
                        size: 13,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BranchLoading extends StatelessWidget {
  const _BranchLoading();
  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      4,
      (_) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(height: 72, decoration: _branchCardDecoration),
        ),
      ),
    ),
  );
}

class _BranchStateView extends StatelessWidget {
  const _BranchStateView({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: _surfaceDecoration,
    child: Column(
      children: [
        Icon(icon, size: 34, color: const Color(0xFF94A3B8)),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba Lagi'),
          ),
        ],
      ],
    ),
  );
}

const _surfaceDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFF1F5F9))),
  boxShadow: [
    BoxShadow(color: Color(0x120F172A), blurRadius: 20, offset: Offset(0, 6)),
  ],
);

const _branchCardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(11)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFD9DCE1))),
  boxShadow: [
    BoxShadow(color: Color(0x0D0F172A), blurRadius: 4, offset: Offset(0, 1)),
  ],
);
