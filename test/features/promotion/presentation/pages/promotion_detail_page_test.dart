import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';
import 'package:ekaplus_ekatunggal/features/promotion/presentation/cubit/promotion_cubit.dart';
import 'package:ekaplus_ekatunggal/features/promotion/presentation/pages/promotion_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the bonus and copies only the promo code', (tester) async {
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: PromotionDetailPage(
          promotion: Promotion(
            id: 'bonus',
            status: 'active',
            title: 'Bonus akhir tahun',
            summary: '',
            content: '',
            promoType: 'Bonus Item',
            bonusItem: 'Bantal',
            bonusQty: 2,
            code: ' ETM-DEC26 ',
          ),
        ),
      ),
    );
    expect(find.text('2 unit'), findsOneWidget);
    expect(find.text('Bantal'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.ensureVisible(find.text('Salin kode'));
    await tester.tap(find.text('Salin kode'));
    await tester.pumpAndSettle();
    expect(copied, 'ETM-DEC26');
    expect(find.text('Kode promo disalin'), findsOneWidget);
  });

  testWidgets('detail layout fits a narrow screen with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: PromotionDetailPage(
          promotion: Promotion(
            id: 'promo-1',
            title: 'Promo akhir pekan untuk pembelian produk pilihan',
            summary: 'Ringkasan promo',
            content: 'Syarat transaksi promo.',
            status: 'active',
            promoType: 'Percentage Discount',
            discountPercentage: 10,
            minimumPurchaseAmount: 5000000,
            maxDiscountAmount: 1000000,
            itemScope: 'all',
            startAt: now.subtract(const Duration(days: 1)),
            endAt: now.add(const Duration(days: 1)),
          ),
        ),
      ),
    );

    expect(find.widgetWithText(AppBar, 'Detail Promo'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(ListView)).dx, 12);

    final termsTab = find.widgetWithText(TextButton, 'Ketentuan Promo');
    final simulatorTab = find.widgetWithText(TextButton, 'Simulasi Diskon');
    await tester.scrollUntilVisible(simulatorTab.hitTestable(), 100);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(termsTab).dx,
      lessThan(tester.getTopLeft(simulatorTab).dx),
    );
    expect(find.text('Syarat transaksi promo.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(simulatorTab);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byType(TextField),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), '4000000');
    await tester.pumpAndSettle();
    expect(find.text('Estimasi diskon: Rp0'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '7500000');
    await tester.pumpAndSettle();
    expect(find.text('Estimasi diskon: Rp750.000'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '15000000');
    await tester.pumpAndSettle();
    expect(find.text('Estimasi diskon: Rp1.000.000'), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      termsTab,
      -120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(termsTab);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Syarat transaksi promo.'), findsOneWidget);

    await tester.ensureVisible(simulatorTab);
    await tester.tap(simulatorTab);
    await tester.pumpAndSettle();
    expect(find.text('Syarat transaksi promo.'), findsNothing);
    expect(find.text('15000000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('centers the detail within 680 dp under a white app bar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: PromotionDetailPage(
          promotion: Promotion(
            id: 'promo',
            title: 'Promo akhir pekan',
            summary: '',
            content: '',
            status: 'active',
          ),
        ),
      ),
    );

    final bounds = tester.getRect(find.byType(ListView));
    expect(bounds.width, 680);
    expect(bounds.center.dx, 500);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.backgroundColor, Colors.white);
  });

  testWidgets('resolver distinguishes loading, retry, and missing detail', (
    tester,
  ) async {
    final cubit = _PromotionCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<PromotionCubit>.value(
          value: cubit,
          child: const PromotionDetailResolverPage(id: 'missing'),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Memuat detail promo'), findsOneWidget);
    cubit.setStatus(PromotionStatus.error);
    await tester.pumpAndSettle();
    expect(find.text('Promo belum dapat dimuat'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    expect(cubit.retries, 1);
    expect(find.bySemanticsLabel('Memuat detail promo'), findsOneWidget);

    cubit.setStatus(PromotionStatus.ready);
    await tester.pumpAndSettle();
    expect(find.text('Promo tidak tersedia'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsNothing);
  });
}

class _PromotionCubit extends Cubit<PromotionState> implements PromotionCubit {
  _PromotionCubit() : super(const PromotionState());

  int retries = 0;

  void setStatus(PromotionStatus status) =>
      emit(PromotionState(status: status));

  @override
  Future<void> load() async {
    retries++;
    setStatus(PromotionStatus.loading);
  }
}
