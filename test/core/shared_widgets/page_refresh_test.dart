import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:ekaplus_ekatunggal/features/account/presentation/pages/account_page.dart';
import 'package:ekaplus_ekatunggal/features/auth/presentation/cubit/auth_session_cubit.dart';
import 'package:ekaplus_ekatunggal/features/auth/presentation/cubit/auth_session_state.dart';
import 'package:ekaplus_ekatunggal/features/wishlist/presentation/pages/wishlist_page.dart';
import 'package:ekaplus_ekatunggal/core/error/failure.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:ekaplus_ekatunggal/features/article/domain/entities/article.dart';
import 'package:ekaplus_ekatunggal/features/article/domain/repositories/article_repository.dart';
import 'package:ekaplus_ekatunggal/features/article/presentation/pages/article_detail_page.dart';
import 'package:ekaplus_ekatunggal/features/category/data/models/category_group_model.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/repositories/category_repository.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/usecases/get_all_category.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/usecases/get_by_type.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/usecases/get_category.dart';
import 'package:ekaplus_ekatunggal/features/category/presentation/bloc/category_bloc.dart';
import 'package:ekaplus_ekatunggal/features/category/presentation/pages/category.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _GuestSession extends Fake implements AuthSessionCubit {
  int checks = 0;
  @override
  AuthSessionState get state => const AuthSessionGuest();
  @override
  Stream<AuthSessionState> get stream => const Stream.empty();
  @override
  Future<void> checkSession() async {
    checks++;
  }
}

class _Categories extends Fake implements CategoryRepository {
  int calls = 0;
  @override
  Future<Either<Failure, List<CategoryGroupModel>>> getGroupByType() async {
    calls++;
    if (calls == 1) return const Right([]);
    if (calls == 2) return const Left(NetworkFailure(message: 'Offline'));
    return const Right([CategoryGroupModel(id: 1, typeName: 'Produk terbaru')]);
  }
}

Article _article(String title) => Article(
  id: '42',
  title: title,
  summary: 'Ringkasan',
  content: 'Isi',
  status: 'published',
  category: 'Berita',
);

class _Articles extends Fake implements ArticleRepository {
  int calls = 0;
  @override
  Future<Article?> getArticleById(String id) async {
    expect(id, '42');
    calls++;
    return calls == 1 ? null : _article('Berita baru');
  }
}

Future<void> _pull(WidgetTester tester) async {
  await tester.dragFrom(const Offset(350, 220), const Offset(0, 350));
  await tester.pumpAndSettle();
}

void main() {
  for (final page in const [AccountPage(), WishlistPage()]) {
    testWidgets('Tarik ke bawah mengecek sesi tamu pada ${page.runtimeType}', (
      tester,
    ) async {
      final session = _GuestSession();
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AuthSessionCubit>.value(
            value: session,
            child: page,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _pull(tester);
      expect(session.checks, 1);
    });
  }

  testWidgets('Kategori bisa ditarik saat kosong, gagal, dan daftar pendek', (
    tester,
  ) async {
    final repo = _Categories();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => CategoryBloc(
            getAllCategory: GetAllCategory(repo),
            getCategory: GetCategory(repo),
            getByType: GetByType(repo),
          ),
          child: const CategoryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada kategori'), findsOneWidget);
    await _pull(tester);
    expect(find.text('Offline'), findsOneWidget);
    await _pull(tester);
    expect(find.text('PRODUK TERBARU'), findsOneWidget);
    await _pull(tester);
    expect(repo.calls, 4);
  });

  testWidgets(
    'Detail artikel memuat ulang ID awal dan dapat dicoba lagi saat kosong',
    (tester) async {
      final repo = _Articles();
      await tester.pumpWidget(
        MaterialApp(
          home: ArticleDetailResolverPage(
            id: '42',
            initial: _article('Berita lama'),
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Berita lama'), findsOneWidget);
      await _pull(tester);
      expect(find.text('Artikel tidak tersedia'), findsOneWidget);
      await _pull(tester);
      expect(find.text('Berita baru'), findsOneWidget);
      expect(repo.calls, 2);
    },
  );

  test('Refresh berakhir ketika data siap atau bloc ditutup', () async {
    final states = StreamController<int>.broadcast(sync: true);
    var done = false;
    final request = refreshBloc(
      states.stream,
      () => states.add(1),
      (value) => value == 2,
    ).whenComplete(() => done = true);
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse);
    states.add(2);
    await request;
    expect(done, isTrue);
    final pending = refreshBloc(states.stream, () {}, (_) => false);
    await states.close();
    await pending;
  });
}
