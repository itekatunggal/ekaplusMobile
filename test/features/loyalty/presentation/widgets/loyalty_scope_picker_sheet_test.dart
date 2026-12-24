import 'package:ekaplus_ekatunggal/features/loyalty/data/repositories/ekapoin_repository_impl.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/presentation/widgets/loyalty_scope_picker_sheet.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const gp = CustomerContext(
    refType: CustomerScopeType.gpid,
    refId: 1001,
    displayName: 'Honda Group',
    gpid: 1001,
    companyCount: 1,
    branchCount: 2,
    descendantBcids: {101, 102},
  );
  const gc = CustomerContext(
    refType: CustomerScopeType.gcid,
    refId: 2001,
    displayName: 'Honda Motor PT',
    gpid: 1001,
    gcid: 2001,
    branchCount: 2,
    descendantBcids: {101, 102},
  );
  const bcBogor = CustomerContext(
    refType: CustomerScopeType.bcid,
    refId: 101,
    displayName: 'Honda Motor PT',
    gpid: 1001,
    gcid: 2001,
    bcid: 101,
    branchCity: 'Bogor',
    descendantBcids: {101},
  );
  const bcPalembang = CustomerContext(
    refType: CustomerScopeType.bcid,
    refId: 102,
    displayName: 'Honda Motor PT',
    gpid: 1001,
    gcid: 2001,
    bcid: 102,
    branchCity: 'Palembang',
    descendantBcids: {102},
  );

  Widget subject() => MaterialApp(
    home: Scaffold(
      body: LoyaltyScopePickerSheet(
        contexts: const [gp, gc, bcBogor, bcPalembang],
        repository: EkapoinRepositoryImpl(_TestLoyaltyService()),
      ),
    ),
  );

  testWidgets('shows the hierarchy with balances for branches', (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(subject());
    await tester.pumpAndSettle();

    expect(find.text('Lihat Rincian Poin'), findsOneWidget);
    expect(find.text('Honda Group'), findsOneWidget);
    expect(find.text('Honda Motor PT'), findsOneWidget);
    expect(find.text('Bogor'), findsOneWidget);
    expect(find.text('Palembang'), findsOneWidget);
    expect(find.text('150'), findsNothing);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
  });

  testWidgets('search keeps matching branch and its parents visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(subject());
    await tester.enterText(find.byType(TextField), 'Bogor');
    await tester.pump();

    expect(find.text('Honda Group'), findsOneWidget);
    expect(find.text('Honda Motor PT'), findsOneWidget);
    expect(find.text('Bogor'), findsNWidgets(2));
    expect(find.text('Palembang'), findsNothing);
  });
}

class _TestLoyaltyService extends LoyaltyService {
  @override
  Future<LoyaltyBalance> getBalance(String bcid) async => LoyaltyBalance(
    totalPoint: bcid == '101' ? 100 : 50,
    redeemedPoint: 0,
    reservedPoint: 0,
    availablePoint: bcid == '101' ? 100 : 50,
    buckets: const [],
  );
}
