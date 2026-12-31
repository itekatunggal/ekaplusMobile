import 'dart:async';
import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';

void main() {
  testWidgets('pull to refresh displays a shimmer until the request finishes', (
    tester,
  ) async {
    final request = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppRefresh(
            onRefresh: () => request.future,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [Text('Data')],
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 420));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(Shimmer), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    request.complete();
    await tester.pumpAndSettle();
    expect(find.byType(Shimmer), findsNothing);
  });

  testWidgets(
    'grid requests a page only near the end and allows retry after failure',
    (tester) async {
      var calls = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      Widget grid(bool failed) => MaterialApp(
        home: Scaffold(
          body: GridView.builder(
            controller: scroll,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
            ),
            itemCount: 21,
            itemBuilder: (_, index) => index == 20
                ? AppPageFooter(
                    key: const ValueKey(1),
                    load: () => calls++,
                    failed: failed,
                    height: double.infinity,
                    label: 'Memuat produk',
                  )
                : Text('Produk $index'),
          ),
        ),
      );
      await tester.pumpWidget(grid(false));
      expect(calls, 0);
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      expect(calls, 1);
      expect(find.byType(Shimmer), findsOneWidget);
      expect(find.byType(AppSkeletonCard), findsOneWidget);
      expect(find.byType(AppLoadingBar), findsNothing);
      await tester.pumpWidget(grid(true));
      await tester.pumpAndSettle();
      expect(calls, 1);
      await tester.tap(find.text('Coba Lagi'));
      expect(calls, 2);
    },
  );
}
