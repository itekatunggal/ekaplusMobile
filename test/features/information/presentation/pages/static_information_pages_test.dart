import 'package:ekaplus_ekatunggal/features/information/presentation/pages/faq_page.dart';
import 'package:ekaplus_ekatunggal/features/information/presentation/pages/legal_information_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FAQ dapat dicari dan jawabannya dapat dibuka', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FaqPage()));

    expect(find.text('Apa itu EKA+?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'lupa password');
    await tester.pump();

    expect(find.text('Bagaimana jika lupa password?'), findsOneWidget);
    expect(find.text('Apa itu EKA+?'), findsNothing);

    await tester.tap(find.text('Bagaimana jika lupa password?'));
    await tester.pumpAndSettle();

    expect(find.textContaining('fitur "Lupa Password"'), findsOneWidget);
  });

  testWidgets('halaman legal membuka tab yang diminta', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LegalInformationPage(initialTab: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kebijakan Privasi'), findsWidgets);
    expect(find.text('1. Pendahuluan'), findsOneWidget);
    expect(find.textContaining('1 Desember 2026'), findsOneWidget);

    await tester.tap(find.text('Syarat & Ketentuan').first);
    await tester.pumpAndSettle();

    expect(find.text('Syarat & Ketentuan'), findsWidgets);
    expect(find.text('Dokumen resmi sedang disiapkan.'), findsOneWidget);
  });
}
