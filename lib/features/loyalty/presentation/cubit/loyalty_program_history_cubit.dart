import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/repositories/loyalty_program_history_repository.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';

enum LoyaltyProgramHistoryStatus { initial, loading, success, failure }

class LoyaltyProgramHistoryState extends Equatable {
  const LoyaltyProgramHistoryState({
    this.status = LoyaltyProgramHistoryStatus.initial,
    this.result,
    this.message,
  });

  final LoyaltyProgramHistoryStatus status;
  final LoyaltyProgramHistoryResult? result;
  final String? message;

  @override
  List<Object?> get props => [status, result, message];
}

class LoyaltyProgramHistoryCubit extends Cubit<LoyaltyProgramHistoryState> {
  LoyaltyProgramHistoryCubit(this._repository, this.scope)
    : super(const LoyaltyProgramHistoryState());

  final LoyaltyProgramHistoryRepository _repository;
  final CustomerContext scope;

  Future<void> load() async {
    emit(
      LoyaltyProgramHistoryState(
        status: LoyaltyProgramHistoryStatus.loading,
        result: state.result,
      ),
    );
    try {
      final result = await _repository.getHistory(scope);
      if (!isClosed) {
        emit(
          LoyaltyProgramHistoryState(
            status: LoyaltyProgramHistoryStatus.success,
            result: result,
          ),
        );
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          const LoyaltyProgramHistoryState(
            status: LoyaltyProgramHistoryStatus.failure,
            message: 'Riwayat program belum dapat dimuat.',
          ),
        );
      }
    }
  }
}
