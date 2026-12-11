import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_program_history.dart';

abstract final class LoyaltyProgramHistoryModel {
  static LoyaltyProgramHistoryItem fromJson(Map<String, dynamic> json) {
    final program = _map(json['program']);
    final customer = _map(json['customer']);
    final participation = _map(json['participation']);
    final progress = _map(participation['progress']);
    final performance = _map(json['performance']);
    final points = _map(json['points']);
    final reward = _map(json['reward']);
    return LoyaltyProgramHistoryItem(
      participationId: _text(json['participation_id']),
      programId: _int(program['id']),
      programCode: _text(program['code']),
      programName: _text(program['name']),
      programType: _text(program['type']),
      shortDescription: _text(program['short_description']),
      description: _text(program['description']),
      startAt: _date(program['start_at']),
      endAt: _date(program['end_at']),
      terms: _list(program['terms']).map(_text).toList(growable: false),
      gpid: _int(customer['gpid']),
      gpName: _text(customer['gp_name']),
      gcid: _int(customer['gcid']),
      gcName: _text(customer['gc_name']),
      bcid: _int(customer['bcid']),
      bcCode: _text(customer['bc_code']),
      bcName: _text(customer['bc_name']),
      branchName: _text(customer['branch_name']),
      branchCity: _text(customer['branch_city']),
      status: LoyaltyProgramStatus.values.byName(
        _text(participation['status']),
      ),
      joinedAt: _date(participation['joined_at']),
      completedAt: _nullableDate(participation['completed_at']),
      lastActivityAt: _nullableDate(participation['last_activity_at']),
      progressUnit: _text(progress['unit']),
      currentValue: _num(progress['current_value']),
      targetValue: _num(progress['target_value']),
      remainingValue: _num(progress['remaining_value']),
      progressPercentage: _num(progress['percentage']).toDouble(),
      invoiceCount: _int(performance['invoice_count']),
      paidInvoiceCount: _int(performance['paid_invoice_count']),
      purchaseAmount: _int(performance['purchase_amount']),
      eligibleAmount: _int(performance['eligible_amount']),
      returnedAmount: _int(performance['returned_amount']),
      earnedPoint: _int(points['earned']),
      pendingPoint: _int(points['pending']),
      expiredPoint: _int(points['expired']),
      rewardName: _text(reward['name']),
      rewardStatus: _text(reward['status']),
      productCategories: _list(json['product_categories'])
          .map((row) => _map(row))
          .map(
            (row) => LoyaltyProgramProductCategory(
              name: _text(row['name']),
              quantity: _num(row['quantity']),
              unit: _text(row['unit']),
              eligibleAmount: _int(row['eligible_amount']),
            ),
          )
          .toList(growable: false),
      milestones: _list(json['milestones'])
          .map((row) => _map(row))
          .map(
            (row) => LoyaltyProgramMilestone(
              name: _text(row['name']),
              targetPercentage: _num(row['target_percentage']).toDouble(),
              achieved: row['achieved'] == true,
              achievedAt: _nullableDate(row['achieved_at']),
            ),
          )
          .toList(growable: false),
      timeline: _list(json['timeline'])
          .map((row) => _map(row))
          .map(
            (row) => LoyaltyProgramTimelineItem(
              event: _text(row['event']),
              title: _text(row['title']),
              description: _text(row['description']),
              occurredAt: _date(row['occurred_at']),
            ),
          )
          .toList(growable: false),
    );
  }

  static Map<String, dynamic> _map(dynamic value) =>
      Map<String, dynamic>.from(value as Map);
  static List<dynamic> _list(dynamic value) => value as List? ?? const [];
  static String _text(dynamic value) => value?.toString() ?? '';
  static num _num(dynamic value) => value is num ? value : num.parse('$value');
  static int _int(dynamic value) => _num(value).toInt();
  static DateTime _date(dynamic value) => DateTime.parse(_text(value));
  static DateTime? _nullableDate(dynamic value) =>
      value == null ? null : DateTime.tryParse(_text(value));
}
