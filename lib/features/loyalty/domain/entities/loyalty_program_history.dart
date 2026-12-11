enum LoyaltyProgramStatus { active, completed, cancelled }

class LoyaltyProgramHistoryItem {
  const LoyaltyProgramHistoryItem({
    required this.participationId,
    required this.programId,
    required this.programCode,
    required this.programName,
    required this.programType,
    required this.shortDescription,
    required this.description,
    required this.startAt,
    required this.endAt,
    required this.terms,
    required this.gpid,
    required this.gpName,
    required this.gcid,
    required this.gcName,
    required this.bcid,
    required this.bcCode,
    required this.bcName,
    required this.branchName,
    required this.branchCity,
    required this.status,
    required this.joinedAt,
    required this.completedAt,
    required this.lastActivityAt,
    required this.progressUnit,
    required this.currentValue,
    required this.targetValue,
    required this.remainingValue,
    required this.progressPercentage,
    required this.invoiceCount,
    required this.paidInvoiceCount,
    required this.purchaseAmount,
    required this.eligibleAmount,
    required this.returnedAmount,
    required this.earnedPoint,
    required this.pendingPoint,
    required this.expiredPoint,
    required this.rewardName,
    required this.rewardStatus,
    required this.productCategories,
    required this.milestones,
    required this.timeline,
  });

  final String participationId;
  final int programId;
  final String programCode;
  final String programName;
  final String programType;
  final String shortDescription;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final List<String> terms;
  final int gpid;
  final String gpName;
  final int gcid;
  final String gcName;
  final int bcid;
  final String bcCode;
  final String bcName;
  final String branchName;
  final String branchCity;
  final LoyaltyProgramStatus status;
  final DateTime joinedAt;
  final DateTime? completedAt;
  final DateTime? lastActivityAt;
  final String progressUnit;
  final num currentValue;
  final num targetValue;
  final num remainingValue;
  final double progressPercentage;
  final int invoiceCount;
  final int paidInvoiceCount;
  final int purchaseAmount;
  final int eligibleAmount;
  final int returnedAmount;
  final int earnedPoint;
  final int pendingPoint;
  final int expiredPoint;
  final String rewardName;
  final String rewardStatus;
  final List<LoyaltyProgramProductCategory> productCategories;
  final List<LoyaltyProgramMilestone> milestones;
  final List<LoyaltyProgramTimelineItem> timeline;
}

class LoyaltyProgramProductCategory {
  const LoyaltyProgramProductCategory({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.eligibleAmount,
  });

  final String name;
  final num quantity;
  final String unit;
  final int eligibleAmount;
}

class LoyaltyProgramMilestone {
  const LoyaltyProgramMilestone({
    required this.name,
    required this.targetPercentage,
    required this.achieved,
    required this.achievedAt,
  });

  final String name;
  final double targetPercentage;
  final bool achieved;
  final DateTime? achievedAt;
}

class LoyaltyProgramTimelineItem {
  const LoyaltyProgramTimelineItem({
    required this.event,
    required this.title,
    required this.description,
    required this.occurredAt,
  });

  final String event;
  final String title;
  final String description;
  final DateTime occurredAt;
}
