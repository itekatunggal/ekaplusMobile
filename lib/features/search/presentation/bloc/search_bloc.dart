// lib/features/search/presentation/bloc/search_bloc.dart

import 'package:ekaplus_ekatunggal/core/error/failure.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/usecases/get_all_category.dart';
import 'package:ekaplus_ekatunggal/features/product/domain/usecases/get_all_product.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import 'package:ekaplus_ekatunggal/features/product/domain/entities/product.dart';
import 'package:ekaplus_ekatunggal/features/category/domain/entities/category.dart';

part 'search_event.dart';
part 'search_state.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final GetAllProduct getAllProduct;
  final GetAllCategory getAllCategory;
  int _revision = 0;
  List<Product> _allProducts = [];
  List<Category> _allCategories = [];

  SearchBloc({required this.getAllProduct, required this.getAllCategory})
    : super(const SearchStateLoading()) {
    on<SearchEventInitial>(_onInitial);
    on<SearchEventQueryChanged>(_onQueryChanged);
    on<SearchEventClearQuery>(_onClearQuery);
  }

  Future<void> _onInitial(
    SearchEventInitial event,
    Emitter<SearchState> emit,
  ) async {
    final revision = ++_revision;
    try {
      emit(const SearchStateLoading());

      final result = await getAllProduct.execute(
        filters: [
          ["hot_deals", "=", "1"],
        ],
      );

      final categories = await getAllCategory.execute(1);
      if (revision != _revision) return;
      Failure? failure;
      result.fold((error) => failure = error, (rows) => _allProducts = rows);
      categories.fold(
        (error) => failure = error,
        (rows) => _allCategories = rows,
      );
      if (failure != null && _allProducts.isEmpty && _allCategories.isEmpty) {
        emit(SearchStateError(failure?.message ?? 'Gagal memuat pencarian'));
        return;
      }
      emit(
        SearchStateInitial(hotDeals: _allProducts, categories: _allCategories),
      );
    } catch (e) {
      if (revision != _revision) return;
      emit(SearchStateError('Gagal memuat data: ${e.toString()}'));
    }
  }

  Future<void> _onQueryChanged(
    SearchEventQueryChanged event,
    Emitter<SearchState> emit,
  ) async {
    final revision = ++_revision;
    final query = event.query.trim();

    if (query.isEmpty && event.filters.isEmpty) {
      emit(
        SearchStateInitial(hotDeals: _allProducts, categories: _allCategories),
      );
      return;
    }

    emit(const SearchStateLoading());
    final result = await getAllProduct.execute(
      page: 1,
      filters: event.filters.isEmpty ? null : event.filters,
      search: query.toLowerCase(),
    );

    if (revision != _revision) return;
    result.fold(
      (failure) {
        emit(SearchStateError(failure.message ?? 'Gagal memuat produk'));
      },
      (products) {
        emit(SearchStateLoaded(query: query, results: products));
      },
    );
  }

  Future<void> _onClearQuery(
    SearchEventClearQuery event,
    Emitter<SearchState> emit,
  ) async {
    ++_revision;
    final hotDeals = _allProducts
        .where((product) => product.isHotDeals == true)
        .take(4)
        .toList();

    emit(SearchStateInitial(hotDeals: hotDeals, categories: _allCategories));
  }
}
