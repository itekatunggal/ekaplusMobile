import 'package:cached_network_image/cached_network_image.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_point_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/widgets/loyalty_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

class LoyaltyRewardDetailPage extends StatefulWidget {
  const LoyaltyRewardDetailPage({
    super.key,
    required this.reward,
    this.availablePointFallback = 0,
  });

  final LoyaltyReward reward;
  final int availablePointFallback;

  @override
  State<LoyaltyRewardDetailPage> createState() =>
      _LoyaltyRewardDetailPageState();
}

class _LoyaltyRewardDetailPageState extends State<LoyaltyRewardDetailPage> {
  static const bool _redemptionEnabled = false;

  bool _submitting = false;
  String? _attemptKey;

  void _showRedemptionUnderDevelopment() {
    AppSnackbar.show(
      context,
      message: 'Fitur penukaran poin masih dalam tahap pengembangan.',
      type: AppSnackbarType.info,
    );
  }

  LoyaltyReward _currentReward(LoyaltyPointState state) =>
      state.rewards
          .where((reward) => reward.id == widget.reward.id)
          .firstOrNull ??
      widget.reward;

  Future<void> _refresh() async {
    final cubit = context.read<LoyaltyPointCubit>();
    await Future.wait([
      cubit.loadBalance(),
      if (cubit.state.rewards.any((reward) => reward.id == widget.reward.id))
        cubit.loadRewards(),
    ]);
  }

  Future<void> _confirmRedeem() async {
    final reward = _currentReward(context.read<LoyaltyPointCubit>().state);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF1F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.card_giftcard_rounded,
                  color: AppColors.primaryColor,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Tukar poin?',
                style: TextStyle(
                  color: Color(0xFF1E293B),
                  fontFamily: AppFonts.primaryFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Anda akan menukar ${formatPoint(reward.pointRequired)} untuk ${reward.name}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontFamily: AppFonts.primaryFont,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Tukar Poin'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _submitting = true;
      _attemptKey ??= '${DateTime.now().microsecondsSinceEpoch}-${reward.id}';
    });
    try {
      final status = await context.read<LoyaltyPointCubit>().redeem(
        reward,
        1,
        idempotencyKey: _attemptKey,
      );
      if (!mounted) return;
      _attemptKey = null;
      AppSnackbar.show(
        context,
        message: status == LoyaltyRedemptionStatus.pending
            ? 'Penukaran poin sedang diproses.'
            : 'Reward berhasil ditukar.',
        type: status == LoyaltyRedemptionStatus.pending
            ? AppSnackbarType.info
            : AppSnackbarType.success,
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      final text = error.toString().toUpperCase();
      final message = text.contains('INSUFFICIENT_POINT')
          ? 'Poin Anda tidak mencukupi untuk menukar hadiah ini.'
          : text.contains('QUOTA_EXHAUSTED')
          ? 'Hadiah ini sudah tidak tersedia.'
          : text.contains('REWARD_INACTIVE') || text.contains('REWARD_EXPIRED')
          ? 'Hadiah ini sudah tidak dapat ditukar.'
          : 'Penukaran belum berhasil. Silakan coba kembali.';
      AppSnackbar.show(context, message: message, type: AppSnackbarType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LoyaltyPointCubit, LoyaltyPointState>(
    builder: (context, state) {
      final reward = _currentReward(state);
      final available =
          state.balance?.availablePoint ?? widget.availablePointFallback;
      final shortage = (reward.pointRequired - available).clamp(
        0,
        reward.pointRequired,
      );
      final canRedeem = reward.available && shortage == 0;

      return CustomHeaderScaffold(
        title: 'Detail Reward',
        subtitle: 'Periksa hadiah sebelum menukar poin',
        showBackButton: true,
        headerHeight: 160,
        contentTop: 124,
        backgroundColor: const Color(0xFFF6F7F9),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 28),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 3,
                      child: _RewardDetailBanner(reward: reward),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _TermsSection(terms: reward.terms),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ),
                  const Text(
                    'Tukar Poin',
                    style: TextStyle(
                      color: Color(0xFF1E293B),
                      fontFamily: AppFonts.primaryFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PointComparison(
                    available: available,
                    requiredPoint: reward.pointRequired,
                  ),
                  const SizedBox(height: 12),
                  _PointSufficiencyNotice(shortage: shortage),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: canRedeem && !_submitting
                          ? (_redemptionEnabled
                                ? _confirmRedeem
                                : _showRedemptionUnderDevelopment)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        disabledBackgroundColor: const Color(0xFFD1D5DB),
                        disabledForegroundColor: const Color(0xFF737373),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: AppFonts.primaryFont,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              !reward.available
                                  ? 'REWARD TIDAK TERSEDIA'
                                  : !_redemptionEnabled
                                  ? 'FITUR DALAM PENGEMBANGAN'
                                  : 'TUKAR ${formatPointNumber(reward.pointRequired)} POIN',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _PointSufficiencyNotice extends StatelessWidget {
  const _PointSufficiencyNotice({required this.shortage});

  final int shortage;

  @override
  Widget build(BuildContext context) {
    final sufficient = shortage == 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: sufficient ? const Color(0xFFDCFCE7) : AppColors.primaryColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        sufficient
            ? 'Poin Anda cukup. Penukaran poin segera hadir'
            : 'Kurang ${formatPointNumber(shortage)} poin untuk menukar reward ini',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: sufficient ? const Color(0xFF15803D) : Colors.white,
          fontFamily: AppFonts.primaryFont,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RewardDetailBanner extends StatelessWidget {
  const _RewardDetailBanner({required this.reward});

  final LoyaltyReward reward;

  @override
  Widget build(BuildContext context) {
    if (reward.resolvedDetailAssetPath != null) {
      return Image.asset(
        reward.resolvedDetailAssetPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _RewardImageFallback(),
      );
    }
    final imageUrl = reward.resolvedDetailImageUrl == null
        ? ''
        : ApiConfig.getImageUrl(reward.resolvedDetailImageUrl);
    if (imageUrl.isEmpty) return const _RewardImageFallback();

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Shimmer.fromColors(
        baseColor: const Color(0xFFE2E8F0),
        highlightColor: const Color(0xFFF8FAFC),
        child: const ColoredBox(color: Colors.white),
      ),
      errorWidget: (_, __, ___) => const _RewardImageFallback(),
    );
  }
}

class _RewardImageFallback extends StatelessWidget {
  const _RewardImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFFFFFBEB),
    child: Center(
      child: Icon(
        Icons.card_giftcard_rounded,
        color: Color(0xFFD97706),
        size: 36,
      ),
    ),
  );
}

class _TermsSection extends StatelessWidget {
  const _TermsSection({required this.terms});

  final List<String> terms;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    color: const Color(0xFFF8FAFC),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Syarat & Ketentuan',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontFamily: AppFonts.primaryFont,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (terms.isEmpty)
          const Text(
            'Syarat dan ketentuan reward belum tersedia.',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontFamily: AppFonts.primaryFont,
              fontSize: 12,
            ),
          )
        else
          for (var index = 0; index < terms.length; index++) ...[
            _TermRow(number: index + 1, text: terms[index]),
            if (index != terms.length - 1) const SizedBox(height: 10),
          ],
      ],
    ),
  );
}

class _TermRow extends StatelessWidget {
  const _TermRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 18,
        child: Text(
          '$number',
          style: const TextStyle(
            color: AppColors.primaryColor,
            fontFamily: AppFonts.primaryFont,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF334155),
            fontFamily: AppFonts.primaryFont,
            fontWeight: FontWeight.w400,
            fontSize: 12,
            // height: 1.35,
          ),
        ),
      ),
    ],
  );
}

class _PointComparison extends StatelessWidget {
  const _PointComparison({
    required this.available,
    required this.requiredPoint,
  });

  final int available;
  final int requiredPoint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFF0C9), Color(0xFFFFFAEC)],
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            child: _PointValue(label: 'POIN TERSEDIA', value: available),
          ),
          const VerticalDivider(
            width: 1,
            thickness: 1,
            color: Color(0xFFD6C9A9),
          ),
          Expanded(
            child: _PointValue(label: 'POIN DIBUTUHKAN', value: requiredPoint),
          ),
        ],
      ),
    ),
  );
}

class _PointValue extends StatelessWidget {
  const _PointValue({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.primaryColor,
          fontFamily: AppFonts.primaryFont,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        formatPointNumber(value),
        style: const TextStyle(
          color: AppColors.primaryColor,
          fontFamily: AppFonts.primaryFont,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}
