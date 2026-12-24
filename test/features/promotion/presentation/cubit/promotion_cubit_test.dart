import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/presentation/cubit/active_company_cubit.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/repositories/promotion_repository.dart';
import 'package:ekaplus_ekatunggal/features/promotion/presentation/cubit/promotion_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ignores an earlier response after switching company scope', () async {
    final company = _CompanyCubit();
    final repository = _PromotionRepository();
    final promoCubit = PromotionCubit(repository, company);
    addTearDown(company.close);
    addTearDown(promoCubit.close);
    expect(promoCubit.state.status, PromotionStatus.noCompany);
    expect(repository.requests, isEmpty);

    final branchLoading = promoCubit.stream.firstWhere(
      (state) => state.scopeIdentity == 'bcid:617',
    );
    company.select(CustomerScopeType.bcid, 617);
    await branchLoading;

    final groupLoading = promoCubit.stream.firstWhere(
      (state) => state.scopeIdentity == 'gcid:25',
    );
    company.select(CustomerScopeType.gcid, 25);
    await groupLoading;
    expect(repository.requests.keys, ['bcid:617', 'gcid:25']);
    expect(promoCubit.state.items, isEmpty);

    final groupReady = promoCubit.stream.firstWhere(
      (state) => state.status == PromotionStatus.ready,
    );
    repository.requests['gcid:25']!.complete([_promo('gc')]);
    expect((await groupReady).items.single.id, 'gc');

    repository.requests['bcid:617']!.complete([_promo('bc')]);
    await Future<void>.delayed(Duration.zero);
    expect(promoCubit.state.items.single.id, 'gc');
  });
}

Promotion _promo(String id) =>
    Promotion(id: id, title: id, summary: '', content: '', status: 'active');

class _CompanyCubit extends Cubit<ActiveCompanyState>
    implements ActiveCompanyCubit {
  _CompanyCubit() : super(const ActiveCompanyInitial());

  void select(CustomerScopeType type, int id) {
    emit(
      ActiveCompanyReady(
        companies: const [],
        activeCompany: null,
        activeBcid: null,
        activeContext: CustomerContext(
          refType: type,
          refId: id,
          displayName: 'Perusahaan',
          descendantBcids: const {617},
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PromotionRepository implements PromotionRepository {
  final requests = <String, Completer<List<Promotion>>>{};

  @override
  Future<List<Promotion>> getPromotions({required CustomerContext scope}) {
    final request = Completer<List<Promotion>>();
    requests[scope.identity] = request;
    return request.future;
  }
}
