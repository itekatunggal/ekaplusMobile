import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:flutter/material.dart';

enum AppBalanceCardSize { compact, regular }

enum AppBalanceCardTone { brand, success }

/// Branded amount card translated from `assets/balance-card-redesign.html`.
///
/// Keep business copy outside this widget so the same Figma treatment can be
/// reused for order totals, invoice balances, or other monetary summaries.
class AppBalanceCard extends StatelessWidget {
  const AppBalanceCard({
    super.key,
    required this.label,
    required this.value,
    this.semanticLabel,
    this.footer,
    this.size = AppBalanceCardSize.regular,
    this.tone = AppBalanceCardTone.brand,
  });

  final String label;
  final String value;
  final String? semanticLabel;
  final Widget? footer;
  final AppBalanceCardSize size;
  final AppBalanceCardTone tone;

  @override
  Widget build(BuildContext context) {
    final foreground = tone == AppBalanceCardTone.success
        ? const Color(0xFF0A5A24)
        : Colors.white;
    return Semantics(
      container: true,
      label: semanticLabel ?? '$label, $value',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F0F172A),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = size == AppBalanceCardSize.compact;
              final targetHeight = compact
                  ? constraints.maxWidth / 3
                  : constraints.maxWidth / 2.35;
              final height = targetHeight.clamp(
                compact ? 104.0 : 128.0,
                compact ? 120.0 : 150.0,
              );
              return ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    painter: _BalanceCardPainter(tone),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: compact ? 14 : 18,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: foreground,
                              fontFamily: AppFonts.primaryFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .15,
                            ),
                          ),
                          SizedBox(height: compact ? 2 : 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              value,
                              maxLines: 1,
                              style: TextStyle(
                                color: foreground,
                                fontFamily: AppFonts.primaryFont,
                                fontSize: compact ? 26 : 28,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                                letterSpacing: -.4,
                              ),
                            ),
                          ),
                          if (footer != null) ...[
                            SizedBox(height: compact ? 6 : 8),
                            footer!,
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BalanceCardPainter extends CustomPainter {
  const _BalanceCardPainter(this.tone);

  final AppBalanceCardTone tone;

  static const _designSize = Size(680, 336);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.save();
    canvas.scale(
      size.width / _designSize.width,
      size.height / _designSize.height,
    );
    final bounds = Offset.zero & _designSize;

    final success = tone == AppBalanceCardTone.success;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-.7, -1),
          end: Alignment(.7, 1),
          colors: success
              ? const [Color(0xFFE1FBE9), Color(0xFFD4F8DF), Color(0xFFC3F3D2)]
              : const [Color(0xFF95012A), Color(0xFF910229), Color(0xFF70011E)],
          stops: const [0, .45, 1],
        ).createShader(bounds),
    );
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-.34, -.62),
          radius: .75,
          colors: success
              ? const [Color(0x3079D99B), Color(0x0079D99B)]
              : const [Color(0x21C00038), Color(0x00C00038)],
        ).createShader(bounds),
    );

    final pink = Path()
      ..moveTo(310, 336)
      ..cubicTo(420, 320, 480, 286, 544, 219)
      ..cubicTo(590, 166, 637, 116, 680, 74)
      ..lineTo(680, 336)
      ..close();
    canvas.drawPath(
      pink,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: success
              ? const [Color(0xFFA4F0BA), Color(0xFF91E9AC), Color(0xFF7DDEA0)]
              : const [Color(0xFFFF0053), Color(0xFFEF0650), Color(0xFFCF0342)],
          stops: const [0, .55, 1],
        ).createShader(bounds),
    );

    final red = Path()
      ..moveTo(464, 336)
      ..cubicTo(525, 271, 601, 208, 680, 176)
      ..lineTo(680, 336)
      ..close();
    canvas.drawPath(
      red,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-.6, -1),
          end: Alignment(.6, 1),
          colors: success
              ? const [Color(0xFF8CE7A8), Color(0xFF6FD492)]
              : const [Color(0xFFCE0040), Color(0xFF9C002B)],
        ).createShader(bounds),
    );

    final dark = Path()
      ..moveTo(514, 336)
      ..cubicTo(563, 285, 626, 258, 680, 243)
      ..lineTo(680, 336)
      ..close();
    canvas.drawPath(
      dark,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment(.2, 1),
          colors: success
              ? const [Color(0xFF76D998), Color(0xFF55C681)]
              : const [Color(0xFFA50030), Color(0xFF62031C)],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BalanceCardPainter oldDelegate) =>
      oldDelegate.tone != tone;
}
