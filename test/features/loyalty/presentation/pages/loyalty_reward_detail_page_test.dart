import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_point_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_reward_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows terms and point shortage from the active customer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final cubit = LoyaltyPointCubit(LoyaltyService(), '');
    addTearDown(cubit.close);
    const reward = LoyaltyReward(
      id: 'gold',
      name: 'Emas 1 gram',
      description: 'Reward emas',
      pointRequired: 500,
      detailAssetPath: 'assets/images/rewards/gold_1gr-detail.png',
      terms: ['Syarat pertama', 'Syarat kedua'],
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(
          home: LoyaltyRewardDetailPage(
            reward: reward,
            availablePointFallback: 203,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Syarat & Ketentuan'), findsOneWidget);
    expect(find.text('Syarat pertama'), findsOneWidget);
    expect(find.text('203'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Kurang 297 poin untuk menukar reward ini'),
      160,
    );
    expect(
      find.text('Kurang 297 poin untuk menukar reward ini'),
      findsOneWidget,
    );
    expect(find.text('FITUR DALAM PENGEMBANGAN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows sufficient point notice when balance meets requirement', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final cubit = LoyaltyPointCubit(LoyaltyService(), '');
    addTearDown(cubit.close);
    const reward = LoyaltyReward(
      id: 'gold',
      name: 'Emas 1 gram',
      description: 'Reward emas',
      pointRequired: 500,
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(
          home: LoyaltyRewardDetailPage(
            reward: reward,
            availablePointFallback: 500,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Poin Anda cukup. Penukaran poin segera hadir'),
      160,
    );
    expect(
      find.text('Poin Anda cukup. Penukaran poin segera hadir'),
      findsOneWidget,
    );
    expect(find.text('FITUR DALAM PENGEMBANGAN'), findsOneWidget);
    expect(find.textContaining('Kurang'), findsNothing);

    await tester.tap(find.text('FITUR DALAM PENGEMBANGAN'));
    await tester.pump();
    expect(
      find.text('Fitur penukaran poin masih dalam tahap pengembangan.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
