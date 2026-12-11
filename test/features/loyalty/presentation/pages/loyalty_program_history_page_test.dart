import 'package:ekaplus_ekatunggal/features/loyalty/data/repositories/mock_loyalty_program_history_repository.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_program_history_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_program_history_page.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const repository = MockLoyaltyProgramHistoryRepository(delay: Duration.zero);

  Future<void> pumpPage(WidgetTester tester, CustomerContext scope) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cubit = LoyaltyProgramHistoryCubit(repository, scope)..load();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Poppins'),
        home: BlocProvider.value(
          value: cubit,
          child: LoyaltyProgramHistoryPage(scope: scope),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('GP menampilkan ringkasan agregat tanpa overflow', (
    tester,
  ) async {
    const scope = CustomerContext(
      refType: CustomerScopeType.gpid,
      refId: 1001,
      displayName: 'Honda Group',
      gpid: 1001,
      descendantBcids: {101, 102, 103, 104, 105},
    );

    await pumpPage(tester, scope);

    expect(find.text('Program'), findsOneWidget);
    expect(find.text('Poin Didapat'), findsOneWidget);
    expect(find.text('Gebyar Belanja Kawat Akhir Tahun'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Gebyar Belanja Kawat Akhir Tahun'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Program Loyalty'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('REALISASI PROGRAM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
