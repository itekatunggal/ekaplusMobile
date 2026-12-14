import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/widgets/company_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'picker shows scoped hierarchy, demo marker, and commits selection',
    (tester) async {
      CustomerContext? selected;
      const gp = CustomerContext(
        refType: CustomerScopeType.gpid,
        refId: 1,
        displayName: 'Honda Group',
        gpid: 1,
        companyCount: 1,
        branchCount: 1,
        descendantBcids: {100},
      );
      const bc = CustomerContext(
        refType: CustomerScopeType.bcid,
        refId: 100,
        displayName: 'Honda Motor PT',
        gpid: 1,
        gcid: 10,
        bcid: 100,
        branchCity: 'Bogor',
        descendantBcids: {100},
      );
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompanyPickerSheet(
              contexts: const [gp, bc],
              activeContext: gp,
              isDemo: true,
              onSelectContext: (value) => selected = value,
            ),
          ),
        ),
      );
      expect(find.text('Pilih Customer'), findsOneWidget);
      expect(find.text('Tambahkan Perusahaan Lainnya'), findsNothing);
      expect(find.text('Data simulasi'), findsOneWidget);
      expect(find.textContaining('Bogor'), findsOneWidget);
      await tester.tap(find.text('Honda Motor PT'));
      expect(selected, bc);
      expect(tester.takeException(), isNull);
    },
  );
}
