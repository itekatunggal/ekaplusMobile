import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class CustomerServiceFormSkeleton extends StatelessWidget {
  const CustomerServiceFormSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
      children: [
        Container(
          height: 86,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFBEFF2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const _ShimmerContent(
            child: Row(
              children: [
                _SkeletonBlock(width: 42, height: 42, radius: 21),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBlock(width: double.infinity, height: 10),
                      SizedBox(height: 8),
                      _SkeletonBlock(width: 180, height: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFF0E4E7)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const _ShimmerContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBlock(width: 58, height: 11),
                SizedBox(height: 8),
                _SkeletonBlock(width: double.infinity, height: 52, radius: 12),
                SizedBox(height: 16),
                _SkeletonBlock(width: 108, height: 11),
                SizedBox(height: 8),
                _SkeletonBlock(width: double.infinity, height: 52, radius: 12),
                SizedBox(height: 16),
                _SkeletonBlock(width: 100, height: 11),
                SizedBox(height: 8),
                _SkeletonBlock(width: double.infinity, height: 136, radius: 12),
                SizedBox(height: 16),
                _SkeletonBlock(width: 124, height: 11),
                SizedBox(height: 8),
                _SkeletonBlock(width: double.infinity, height: 76, radius: 12),
                SizedBox(height: 16),
                _SkeletonBlock(width: double.infinity, height: 48, radius: 12),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class CustomerServiceHistorySkeleton extends StatelessWidget {
  const CustomerServiceHistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
    children: [
      _skeletonCard(height: 74),
      const SizedBox(height: 14),
      const _ShimmerContent(
        child: Row(
          children: [
            _SkeletonBlock(width: 74, height: 32, radius: 16),
            SizedBox(width: 8),
            _SkeletonBlock(width: 80, height: 32, radius: 16),
            SizedBox(width: 8),
            _SkeletonBlock(width: 78, height: 32, radius: 16),
          ],
        ),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < 4; i++) ...[
        _skeletonCard(height: 106),
        const SizedBox(height: 10),
      ],
    ],
  );
}

class CustomerServiceDetailSkeleton extends StatelessWidget {
  const CustomerServiceDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
    children: [
      _skeletonCard(height: 74),
      const SizedBox(height: 14),
      _skeletonCard(height: 210),
      const SizedBox(height: 14),
      _skeletonCard(height: 110),
      const SizedBox(height: 14),
      _skeletonCard(height: 120),
    ],
  );
}

class CustomerServiceIconSkeleton extends StatelessWidget {
  const CustomerServiceIconSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const _ShimmerContent(
    child: _SkeletonBlock(width: 40, height: 40, radius: 10),
  );
}

Widget _skeletonCard({required double height}) => Container(
  height: height,
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: Colors.white,
    border: Border.all(color: const Color(0xFFF1F5F9)),
    borderRadius: BorderRadius.circular(16),
  ),
  child: const _ShimmerContent(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SkeletonBlock(width: 138, height: 12),
        SizedBox(height: 8),
        _SkeletonBlock(width: 220, height: 10),
        SizedBox(height: 6),
        _SkeletonBlock(width: 160, height: 8),
      ],
    ),
  ),
);

class _ShimmerContent extends StatelessWidget {
  const _ShimmerContent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: const Color(0xFFE2E8F0),
    highlightColor: const Color(0xFFF8FAFC),
    child: child,
  );
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.width,
    required this.height,
    this.radius = 5,
  });

  final double width;
  final double height;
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
