import 'package:ekaplus_ekatunggal/features/loyalty/data/repositories/mock_loyalty_program_history_repository.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_program_history_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_program_history_page.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('BC tanpa program menampilkan empty state khusus', (
    tester,
  ) async {
    const scope = CustomerContext(
      refType: CustomerScopeType.bcid,
      refId: 105,
      displayName: 'DEMO-BC-105',
      gpid: 1001,
      gcid: 2003,
      bcid: 105,
      descendantBcids: {105},
    );
    const repository = MockLoyaltyProgramHistoryRepository(
      delay: Duration.zero,
    );
    final cubit = LoyaltyProgramHistoryCubit(repository, scope)..load();
    addTearDown(cubit.close);
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Poppins'),
        home: BlocProvider.value(
          value: cubit,
          child: const LoyaltyProgramHistoryPage(scope: scope),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('loyalty-program-empty-state')),
      findsOneWidget,
    );
    expect(find.text('Belum Pernah Mengikuti Program'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
