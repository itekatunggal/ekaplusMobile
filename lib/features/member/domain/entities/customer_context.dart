import 'package:equatable/equatable.dart';

enum CustomerScopeType { nbid, gpid, gcid, bcid }

class CustomerContext extends Equatable {
  const CustomerContext({
    required this.refType,
    required this.refId,
    required this.displayName,
    required this.descendantBcids,
    this.gpid,
    this.gcid,
    this.bcid,
    this.branchId,
    this.branchCustomerCode,
    this.branchName,
    this.branchCity,
    this.parentGpid,
    this.parentGcid,
    this.companyCount = 0,
    this.branchCount = 0,
  });

  final CustomerScopeType refType;
  final int refId;
  final String displayName;
  final int? gpid;
  final int? gcid;
  final int? bcid;
  final int? branchId;
  final String? branchCustomerCode;
  final String? branchName;
  final String? branchCity;
  final int? parentGpid;
  final int? parentGcid;
  final int companyCount;
  final int branchCount;
  final Set<int> descendantBcids;

  String get identity => '${refType.name}:$refId';
  bool get isBranch => refType == CustomerScopeType.bcid;

  String get subtitle => switch (refType) {
    CustomerScopeType.nbid => 'National Brand',
    CustomerScopeType.gpid =>
      'Grup Perusahaan • $companyCount perusahaan • $branchCount cabang',
    CustomerScopeType.gcid => 'Perusahaan • $branchCount cabang',
    CustomerScopeType.bcid =>
      (branchCity ?? '').trim().isEmpty
          ? 'Customer aktif'
          : 'Customer aktif • ${branchCity!.trim()}',
  };

  @override
  List<Object?> get props => [
    refType,
    refId,
    displayName,
    gpid,
    gcid,
    bcid,
    branchId,
    branchCustomerCode,
    branchName,
    branchCity,
    parentGpid,
    parentGcid,
    companyCount,
    branchCount,
    ...descendantBcids.toList()..sort(),
  ];
}
