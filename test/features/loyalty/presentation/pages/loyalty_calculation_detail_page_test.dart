import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/cubit/loyalty_calculation_cubit.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/pages/loyalty_calculation_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('shows the source customer only for earned-point activity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = LoyaltyCalculationCubit(
      LoyaltyService(),
      1001,
      demoState: LoyaltyCalculationState(
        status: LoyaltyCalculationStatus.success,
        ledger: const LoyaltyLedger(
          calculationId: 999,
          calculationName: 'DUMMY-HONDA-2026',
          earnedPoint: 203,
          periodName: 'Periode 2026',
          ready: true,
          expired: false,
        ),
        activities: [
          LoyaltyPointActivity(
            id: 'earned-1',
            title: 'Poin dari pembelian',
            description: 'Honda Music PT - Sidoarjo',
            point: 120,
            type: LoyaltyPointActivityType.earned,
            occurredAt: DateTime(2026, 12, 1),
            branchCustomerCode: 'DEMO-BC-104',
          ),
          LoyaltyPointActivity(
            id: 'used-1',
            title: 'Voucher Belanja',
            description: 'Penggunaan poin',
            point: 20,
            type: LoyaltyPointActivityType.used,
            occurredAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const LoyaltyCalculationDetailPage(
            groupParentName: 'Honda Music PT',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CUSTOMER AKTIF'), findsOneWidget);
    expect(find.text('HONDA MUSIC PT'), findsOneWidget);
    expect(find.text('EKAPOINT'), findsOneWidget);
    expect(find.text('203'), findsOneWidget);
    expect(find.text('Poin Tersedia'), findsOneWidget);
    expect(find.text('Tukar Poin'), findsOneWidget);
    expect(find.text('Dari Honda Music PT - Sidoarjo'), findsOneWidget);
    expect(find.text('Dari Penggunaan poin'), findsNothing);
  });
}
