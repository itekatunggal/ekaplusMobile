import 'package:bloc/bloc.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/ekapoin_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/active_member_company.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/repositories/customer_context_repository.dart';

abstract class ActiveCompanyState {
  const ActiveCompanyState();
}

class ActiveCompanyInitial extends ActiveCompanyState {
  const ActiveCompanyInitial();
}

class ActiveCompanyLoading extends ActiveCompanyState {
  const ActiveCompanyLoading();
}

class ActiveCompanyReady extends ActiveCompanyState {
  const ActiveCompanyReady({
    required this.companies,
    required this.activeCompany,
    required this.activeBcid,
    this.availableContexts = const [],
    this.activeContext,
    this.isDemo = false,
  });

  final List<ActiveMemberCompany> companies;
  final ActiveMemberCompany? activeCompany;
  final int? activeBcid;
  final List<CustomerContext> availableContexts;
  final CustomerContext? activeContext;
  final bool isDemo;
}

class ActiveCompanyError extends ActiveCompanyState {
  const ActiveCompanyError(this.message);
  final String message;
}

class ActiveCompanyCubit extends Cubit<ActiveCompanyState> {
  ActiveCompanyCubit({
    required CustomerContextRepository customerContextRepository,
    required EkapoinRepository ekapoinRepository,
  }) : _repository = customerContextRepository,
       _ekapoinRepository = ekapoinRepository,
       super(const ActiveCompanyInitial());

  final CustomerContextRepository _repository;
  final EkapoinRepository _ekapoinRepository;
  int _requestVersion = 0;

  Future<String> _userId() async {
    final user = await SessionManager.getCurrentUser();
    return (user?['id'] ?? user?['user_id'] ?? 'anonymous').toString();
  }

  Future<void> loadCompaniesAndResolveActive({bool force = false}) async {
    if (!force && state is ActiveCompanyLoading) return;
    final version = ++_requestVersion;
    emit(const ActiveCompanyLoading());
    try {
      final result = await _repository.load();
      if (version != _requestVersion || isClosed) return;
      final userId = await _userId();
      final stored = await SessionManager.getActiveCustomerContext(
        userId: userId,
        dataMode: _repository.dataMode,
      );
      CustomerContext? selected;
      if (stored != null) {
        final identity = '${stored['ref_type']}:${stored['ref_id']}';
        for (final context in result.contexts) {
          if (context.identity == identity) selected = context;
        }
      }
      if (selected == null && !_repository.isDemo) {
        final legacyBcid = await SessionManager.getActiveBranchCustomerId();
        for (final context in result.contexts) {
          if (context.bcid == legacyBcid) selected = context;
        }
      }
      selected ??= result.contexts.isEmpty ? null : result.contexts.first;
      if (selected != null) {
        await _persist(selected, userId);
      } else {
        await SessionManager.clearActiveCustomerContext(
          userId: userId,
          dataMode: _repository.dataMode,
        );
      }
      if (version != _requestVersion || isClosed) return;
      emit(_ready(result, selected));
    } catch (error) {
      if (version != _requestVersion || isClosed) return;
      emit(ActiveCompanyError('Gagal memuat perusahaan aktif: $error'));
    }
  }

  ActiveCompanyReady _ready(
    CustomerContextResult result,
    CustomerContext? context,
  ) {
    ActiveMemberCompany? company;
    if (context?.isBranch == true) {
      for (final candidate in result.companies) {
        if (candidate.branchCustomerId == context!.bcid) company = candidate;
      }
    }
    return ActiveCompanyReady(
      companies: result.companies,
      activeCompany: company,
      activeBcid: context?.isBranch == true ? context?.bcid : null,
      availableContexts: result.contexts,
      activeContext: context,
      isDemo: _repository.isDemo,
    );
  }

  Future<void> _persist(CustomerContext context, String userId) async {
    await SessionManager.saveActiveCustomerContext(
      userId: userId,
      dataMode: _repository.dataMode,
      refType: context.refType.name,
      refId: context.refId,
    );
    if (!_repository.isDemo && context.isBranch && context.bcid != null) {
      await SessionManager.saveActiveBranchCustomerId(context.bcid!);
    } else if (!_repository.isDemo) {
      await SessionManager.clearActiveBranchCustomerId();
    }
  }

  Future<bool> setActiveContext(CustomerContext selected) async {
    final current = state;
    if (current is! ActiveCompanyReady) return false;
    CustomerContext? allowed;
    for (final item in current.availableContexts) {
      if (item.identity == selected.identity) allowed = item;
    }
    if (allowed == null) return false;
    if (current.activeContext?.identity == allowed.identity) return true;
    final userId = await _userId();
    await _persist(allowed, userId);
    _ekapoinRepository.clearCache();
    emit(
      ActiveCompanyReady(
        companies: current.companies,
        activeCompany: allowed.isBranch
            ? current.companies
                  .where((item) => item.branchCustomerId == allowed!.bcid)
                  .firstOrNull
            : null,
        activeBcid: allowed.isBranch ? allowed.bcid : null,
        availableContexts: current.availableContexts,
        activeContext: allowed,
        isDemo: current.isDemo,
      ),
    );
    return true;
  }

  Future<bool> setActiveCompany(ActiveMemberCompany company) async {
    final current = state;
    if (current is! ActiveCompanyReady) return false;
    for (final context in current.availableContexts) {
      if (context.bcid == company.branchCustomerId) {
        return setActiveContext(context);
      }
    }
    return false;
  }

  Future<void> refreshCompanies() => loadCompaniesAndResolveActive(force: true);

  Future<void> reset() async {
    ++_requestVersion;
    _ekapoinRepository.clearCache();
    await SessionManager.clearActiveBranchCustomerId();
    emit(const ActiveCompanyInitial());
  }
}
