import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_point_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_reward_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses active customer point and fits a 320dp screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final cubit = LoyaltyPointCubit(LoyaltyService(), '');
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(
          home: LoyaltyRewardListPage(initialAvailablePoint: 350),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reward-available-point')), findsOneWidget);
    expect(find.text('350'), findsOneWidget);
    expect(find.text('300 poin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
