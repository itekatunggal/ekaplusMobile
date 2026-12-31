import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// A compact placeholder for actions, input suffixes and image previews.
class AppLoadingBar extends StatelessWidget {
  const AppLoadingBar({
    super.key,
    this.width = 64,
    this.height = 12,
    this.label = 'Memuat',
  });
  final double width, height;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: Shimmer.fromColors(
      baseColor: const Color(0xFFBCC6D3),
      highlightColor: const Color(0xFFF1F3F6),
      enabled: !MediaQuery.disableAnimationsOf(context),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    ),
  );
}

/// Transparent gaps keep the title, subtitle and amount distinct under Shimmer.
class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({super.key, required this.height, this.grid = false});
  final double height;
  final bool grid;

  Widget _line(double fraction, double thickness) => FractionallySizedBox(
    widthFactor: fraction,
    alignment: Alignment.centerLeft,
    child: Container(
      height: thickness,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (grid) Expanded(child: _line(1, double.infinity)),
          if (grid) const SizedBox(height: 10),
          _line(.68, 11),
          if (grid) const SizedBox(height: 7),
          _line(.44, 8),
          if (height >= 64) ...[
            if (grid) const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _line(.56, 12)),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _line(.38, 14),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class AppShimmer extends StatelessWidget {
  const AppShimmer({super.key, required this.label, required this.heights});

  final String label;
  final List<double> heights;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: Shimmer.fromColors(
      baseColor: const Color(0xFFE2E6EC),
      highlightColor: const Color(0xFFF1F3F6),
      enabled: !MediaQuery.disableAnimationsOf(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, height) in heights.indexed) ...[
            if (index > 0) const SizedBox(height: 12),
            if (height >= 48)
              AppSkeletonCard(height: height)
            else
              Container(
                height: height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

class AppPageLoading extends StatelessWidget {
  const AppPageLoading({
    super.key,
    required this.label,
    this.heights = const [86, 108, 108, 108],
  });
  final String label;
  final List<double> heights;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(12),
    child: AppShimmer(label: label, heights: heights),
  );
}

/// The lazy list mounts this footer when the last row approaches the viewport.
/// Key it by page so a short or filtered page can request the next one too.
class AppPageFooter extends StatefulWidget {
  const AppPageFooter({
    required super.key,
    this.emptyMessage,
    required this.load,
    required this.failed,
    required this.height,
    required this.label,
  });
  final String? emptyMessage;
  final VoidCallback load;
  final bool failed;
  final double height;
  final String label;

  @override
  State<AppPageFooter> createState() => _AppPageFooterState();
}

class _AppPageFooterState extends State<AppPageFooter> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.failed) widget.load();
    });
  }

  @override
  Widget build(BuildContext context) => widget.failed
      ? Center(
          child: TextButton(
            onPressed: widget.load,
            child: const Text('Coba Lagi'),
          ),
        )
      : widget.height.isInfinite
      ? Semantics(
          label: widget.label,
          child: Shimmer.fromColors(
            baseColor: const Color(0xFFE2E6EC),
            highlightColor: const Color(0xFFF1F3F6),
            enabled: !MediaQuery.disableAnimationsOf(context),
            child: const AppSkeletonCard(height: double.infinity, grid: true),
          ),
        )
      : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.emptyMessage case final message?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            AppShimmer(
              label: widget.label,
              heights: List.filled(
                widget.emptyMessage == null ? 1 : 3,
                widget.height,
              ),
            ),
          ],
        );
}

class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    this.edgeOffset = 0,
    required this.child,
  });
  final double edgeOffset;
  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<AppRefresh> createState() => _AppRefreshState();
}

class _AppRefreshState extends State<AppRefresh> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator.noSpinner(
    onRefresh: _refresh,
    child: Stack(
      children: [
        widget.child,
        if (_refreshing)
          Positioned(
            top: widget.edgeOffset,
            left: 12,
            right: 12,
            child: const IgnorePointer(
              child: AppShimmer(label: 'Memperbarui data', heights: [8]),
            ),
          ),
      ],
    ),
  );
}
