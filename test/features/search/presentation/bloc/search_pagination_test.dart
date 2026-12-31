import 'package:dartz/dartz.dart';
import 'package:ekaplus_ekatunggal/core/error/failure.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/usecases/get_all_category.dart';
import 'package:ekaplus_ekatunggal/features/product/domain/entities/product.dart';
import 'package:ekaplus_ekatunggal/features/product/domain/usecases/get_all_product.dart';
import 'package:ekaplus_ekatunggal/features/search/presentation/bloc/search_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Categories extends Fake implements GetAllCategory {}

class _Products extends Fake implements GetAllProduct {
  final pages = <int>[];
  @override
  Future<Either<Failure, List<Product>>> execute({
    int page = 1,
    int limit = 20,
    String? search,
    List<List<dynamic>>? filters,
    List<List<String>>? orderBy,
    List<String>? fields,
  }) async {
    pages.add(page);
    expect(search, 'kain');
    expect(filters, [
      ['item_category', '=', 7],
    ]);
    if (pages.length == 2) return const Left(NetworkFailure());
    return Right(
      List.generate(
        page == 1 ? limit : 1,
        (i) => Product(id: (page - 1) * limit + i, name: 'Barang $i'),
      ),
    );
  }
}

void main() {
  test(
    'search preserves filters and previous results on retry, then stops at the last page',
    () async {
      final products = _Products();
      final bloc = SearchBloc(
        getAllProduct: products,
        getAllCategory: _Categories(),
      );
      addTearDown(bloc.close);
      Future<SearchStateLoaded> dispatch(SearchEvent event) async {
        final future = bloc.stream.firstWhere(
          (s) =>
              s is SearchStateLoaded &&
              (s.loadMoreFailed ||
                  s.page == 2 ||
                  event is SearchEventQueryChanged),
        );
        bloc.add(event);
        return await future as SearchStateLoaded;
      }

      final first = await dispatch(
        const SearchEventQueryChanged(
          'Kain',
          filters: [
            ['item_category', '=', 7],
          ],
        ),
      );
      expect(first.hasMore, isTrue);
      final failed = await dispatch(const SearchEventNextPage());
      expect(failed.results, first.results);
      expect(failed.loadMoreFailed, isTrue);
      final last = await dispatch(const SearchEventNextPage());
      expect(last.results, hasLength(21));
      expect(last.hasMore, isFalse);
      bloc.add(const SearchEventNextPage());
      await Future<void>.delayed(Duration.zero);
      expect(products.pages, [1, 2, 2]);
    },
  );
}
