import 'package:ekaplus_ekatunggal/core/shared_widgets/app_balance_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menyediakan ukuran compact dan regular yang proporsional', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(
                width: 336,
                child: AppBalanceCard(
                  key: Key('compact-card'),
                  label: 'TOTAL PESANAN',
                  value: 'Rp 30.000.000',
                  size: AppBalanceCardSize.compact,
                ),
              ),
              SizedBox(
                width: 336,
                child: AppBalanceCard(
                  key: Key('regular-card'),
                  label: 'TOTAL TAGIHAN',
                  value: 'Rp 80.000.000',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const Key('compact-card'))).height, 112);
    expect(
      tester.getSize(find.byKey(const Key('regular-card'))).height,
      closeTo(143, .1),
    );
  });
}
