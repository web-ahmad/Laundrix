import 'package:equatable/equatable.dart';

// ─── Employment type ────────────────────────────────────────────────────────

enum EmploymentType { salary, pieceRate, contract }

extension EmploymentTypeExt on EmploymentType {
  String get key {
    switch (this) {
      case EmploymentType.salary:
        return 'salary';
      case EmploymentType.pieceRate:
        return 'piece_rate';
      case EmploymentType.contract:
        return 'contract';
    }
  }

  String get label {
    switch (this) {
      case EmploymentType.salary:
        return 'Monthly Salary';
      case EmploymentType.pieceRate:
        return 'Piece Rate';
      case EmploymentType.contract:
        return 'Contract';
    }
  }

  static EmploymentType fromKey(String? key) {
    switch (key) {
      case 'piece_rate':
        return EmploymentType.pieceRate;
      case 'contract':
        return EmploymentType.contract;
      default:
        return EmploymentType.salary;
    }
  }
}

/// Kaam ki qism — piece rate isi hisab se lagta hai.
class WorkType {
  static const iron = 'iron';
  static const wash = 'wash';
  static const fold = 'fold';
  static const pack = 'pack';
  static const stitch = 'stitch';

  static const all = [iron, wash, fold, pack, stitch];

  static String label(String key) {
    switch (key) {
      case iron:
        return 'Iron';
      case wash:
        return 'Wash';
      case fold:
        return 'Fold';
      case pack:
        return 'Pack';
      case stitch:
        return 'Stitch';
      default:
        return key;
    }
  }
}

// ─── Attendance ─────────────────────────────────────────────────────────────

enum AttendanceStatus { present, absent, leave, halfDay, holiday }

extension AttendanceStatusExt on AttendanceStatus {
  String get key {
    switch (this) {
      case AttendanceStatus.present:
        return 'present';
      case AttendanceStatus.absent:
        return 'absent';
      case AttendanceStatus.leave:
        return 'leave';
      case AttendanceStatus.halfDay:
        return 'half_day';
      case AttendanceStatus.holiday:
        return 'holiday';
    }
  }

  String get label {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.leave:
        return 'Leave';
      case AttendanceStatus.halfDay:
        return 'Half Day';
      case AttendanceStatus.holiday:
        return 'Holiday';
    }
  }

  static AttendanceStatus fromKey(String? key) {
    switch (key) {
      case 'absent':
        return AttendanceStatus.absent;
      case 'leave':
        return AttendanceStatus.leave;
      case 'half_day':
        return AttendanceStatus.halfDay;
      case 'holiday':
        return AttendanceStatus.holiday;
      default:
        return AttendanceStatus.present;
    }
  }
}

class AttendanceEntity extends Equatable {
  final String id;
  final String employeeId;
  final String? employeeName;
  final DateTime date;
  final AttendanceStatus status;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final double overtimeHours;
  final String? note;

  const AttendanceEntity({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.date,
    this.status = AttendanceStatus.present,
    this.checkIn,
    this.checkOut,
    this.overtimeHours = 0,
    this.note,
  });

  factory AttendanceEntity.fromMap(Map<String, dynamic> data) {
    return AttendanceEntity(
      id: data['id'].toString(),
      employeeId: data['employee_id'].toString(),
      employeeName: data['users'] is Map
          ? (data['users'] as Map)['name'] as String?
          : null,
      date: DateTime.parse(data['date']),
      status: AttendanceStatusExt.fromKey(data['status']),
      checkIn:
          data['check_in'] != null ? DateTime.parse(data['check_in']) : null,
      checkOut:
          data['check_out'] != null ? DateTime.parse(data['check_out']) : null,
      overtimeHours: (data['overtime_hours'] as num?)?.toDouble() ?? 0,
      note: data['note'],
    );
  }

  @override
  List<Object?> get props => [id, employeeId, date, status, overtimeHours];
}

// ─── Piece rate ─────────────────────────────────────────────────────────────

class PieceRateEntity extends Equatable {
  final String id;
  final String businessId;

  /// null = poore business ka default rate.
  final String? employeeId;
  final String? employeeName;
  final String garmentCategory;
  final String workType;
  final double rate;
  final bool isActive;

  const PieceRateEntity({
    required this.id,
    required this.businessId,
    this.employeeId,
    this.employeeName,
    required this.garmentCategory,
    this.workType = WorkType.iron,
    this.rate = 0,
    this.isActive = true,
  });

  bool get isDefault => employeeId == null;

  String get label =>
      '${WorkType.label(workType)} $garmentCategory — Rs. ${rate.toStringAsFixed(0)}';

  factory PieceRateEntity.fromMap(Map<String, dynamic> data) {
    return PieceRateEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      employeeId: data['employee_id']?.toString(),
      employeeName: data['users'] is Map
          ? (data['users'] as Map)['name'] as String?
          : null,
      garmentCategory: data['garment_category'] ?? '',
      workType: data['work_type'] ?? WorkType.iron,
      rate: (data['rate'] as num?)?.toDouble() ?? 0,
      isActive: data['is_active'] ?? true,
    );
  }

  @override
  List<Object?> get props =>
      [id, employeeId, garmentCategory, workType, rate, isActive];
}

// ─── Work assignment ────────────────────────────────────────────────────────

enum AssignmentStatus { assigned, inProgress, completed, rejected, cancelled }

extension AssignmentStatusExt on AssignmentStatus {
  String get key {
    switch (this) {
      case AssignmentStatus.assigned:
        return 'assigned';
      case AssignmentStatus.inProgress:
        return 'in_progress';
      case AssignmentStatus.completed:
        return 'completed';
      case AssignmentStatus.rejected:
        return 'rejected';
      case AssignmentStatus.cancelled:
        return 'cancelled';
    }
  }

  String get label {
    switch (this) {
      case AssignmentStatus.assigned:
        return 'Assigned';
      case AssignmentStatus.inProgress:
        return 'In Progress';
      case AssignmentStatus.completed:
        return 'Completed';
      case AssignmentStatus.rejected:
        return 'Rejected';
      case AssignmentStatus.cancelled:
        return 'Cancelled';
    }
  }

  static AssignmentStatus fromKey(String? key) {
    switch (key) {
      case 'in_progress':
        return AssignmentStatus.inProgress;
      case 'completed':
        return AssignmentStatus.completed;
      case 'rejected':
        return AssignmentStatus.rejected;
      case 'cancelled':
        return AssignmentStatus.cancelled;
      default:
        return AssignmentStatus.assigned;
    }
  }
}

class WorkAssignmentEntity extends Equatable {
  final String id;
  final String? orderId;
  final String? orderNumber;
  final String? employeeId;
  final String? employeeName;
  final String? supplierId;
  final String? supplierName;
  final String garmentCategory;
  final String workType;
  final double quantity;
  final double rate;
  final double earning;
  final AssignmentStatus status;
  final DateTime? expectedCompletion;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final double rejectedQuantity;
  final bool damageReported;
  final String? remarks;
  final DateTime createdAt;

  const WorkAssignmentEntity({
    required this.id,
    this.orderId,
    this.orderNumber,
    this.employeeId,
    this.employeeName,
    this.supplierId,
    this.supplierName,
    required this.garmentCategory,
    this.workType = WorkType.iron,
    this.quantity = 1,
    this.rate = 0,
    this.earning = 0,
    this.status = AssignmentStatus.assigned,
    this.expectedCompletion,
    this.startedAt,
    this.completedAt,
    this.rejectedQuantity = 0,
    this.damageReported = false,
    this.remarks,
    required this.createdAt,
  });

  bool get isOutsourced => supplierId != null;

  String get workerName =>
      employeeName ?? supplierName ?? 'Unassigned';

  /// Deadline guzar gayi aur kaam abhi bhi baqi hai.
  bool get isDelayed {
    if (expectedCompletion == null) return false;
    final end = completedAt ?? DateTime.now();
    return end.isAfter(expectedCompletion!) &&
        status != AssignmentStatus.cancelled;
  }

  factory WorkAssignmentEntity.fromMap(Map<String, dynamic> data) {
    String? nested(String key, String field) =>
        data[key] is Map ? (data[key] as Map)[field] as String? : null;

    return WorkAssignmentEntity(
      id: data['id'].toString(),
      orderId: data['order_id']?.toString(),
      orderNumber: nested('orders', 'order_number'),
      employeeId: data['employee_id']?.toString(),
      employeeName: nested('users', 'name'),
      supplierId: data['supplier_id']?.toString(),
      supplierName: nested('suppliers', 'name'),
      garmentCategory: data['garment_category'] ?? '',
      workType: data['work_type'] ?? WorkType.iron,
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0,
      rate: (data['rate'] as num?)?.toDouble() ?? 0,
      earning: (data['earning'] as num?)?.toDouble() ?? 0,
      status: AssignmentStatusExt.fromKey(data['status']),
      expectedCompletion: data['expected_completion'] != null
          ? DateTime.parse(data['expected_completion'])
          : null,
      startedAt:
          data['started_at'] != null ? DateTime.parse(data['started_at']) : null,
      completedAt: data['completed_at'] != null
          ? DateTime.parse(data['completed_at'])
          : null,
      rejectedQuantity: (data['rejected_quantity'] as num?)?.toDouble() ?? 0,
      damageReported: data['damage_reported'] ?? false,
      remarks: data['remarks'],
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, status, quantity, earning, completedAt];
}

// ─── Vendor work slip ───────────────────────────────────────────────────────

enum WorkSlipStatus { sent, partial, returned, cancelled }

extension WorkSlipStatusExt on WorkSlipStatus {
  String get key => name;

  String get label {
    switch (this) {
      case WorkSlipStatus.sent:
        return 'Sent';
      case WorkSlipStatus.partial:
        return 'Partially Returned';
      case WorkSlipStatus.returned:
        return 'Returned';
      case WorkSlipStatus.cancelled:
        return 'Cancelled';
    }
  }

  static WorkSlipStatus fromKey(String? key) {
    switch (key) {
      case 'partial':
        return WorkSlipStatus.partial;
      case 'returned':
        return WorkSlipStatus.returned;
      case 'cancelled':
        return WorkSlipStatus.cancelled;
      default:
        return WorkSlipStatus.sent;
    }
  }
}

class WorkSlipItem extends Equatable {
  final String id;
  final String garmentCategory;
  final String workType;
  final double quantity;
  final double rate;
  final double returnedQuantity;

  const WorkSlipItem({
    this.id = '',
    required this.garmentCategory,
    this.workType = WorkType.wash,
    this.quantity = 1,
    this.rate = 0,
    this.returnedQuantity = 0,
  });

  double get total => quantity * rate;

  factory WorkSlipItem.fromMap(Map<String, dynamic> data) {
    return WorkSlipItem(
      id: data['id'].toString(),
      garmentCategory: data['garment_category'] ?? '',
      workType: data['work_type'] ?? WorkType.wash,
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0,
      rate: (data['rate'] as num?)?.toDouble() ?? 0,
      returnedQuantity: (data['returned_quantity'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, garmentCategory, quantity, rate];
}

class VendorWorkSlipEntity extends Equatable {
  final String id;
  final String supplierId;
  final String? supplierName;
  final String slipNumber;
  final WorkSlipStatus status;
  final DateTime sentAt;
  final DateTime? expectedReturn;
  final DateTime? returnedAt;
  final double totalAmount;
  final String? notes;
  final List<WorkSlipItem> items;

  const VendorWorkSlipEntity({
    required this.id,
    required this.supplierId,
    this.supplierName,
    this.slipNumber = '',
    this.status = WorkSlipStatus.sent,
    required this.sentAt,
    this.expectedReturn,
    this.returnedAt,
    this.totalAmount = 0,
    this.notes,
    this.items = const [],
  });

  bool get isOverdue =>
      expectedReturn != null &&
      returnedAt == null &&
      DateTime.now().isAfter(expectedReturn!) &&
      status != WorkSlipStatus.cancelled;

  double get totalQuantity => items.fold(0.0, (s, i) => s + i.quantity);

  factory VendorWorkSlipEntity.fromMap(Map<String, dynamic> data) {
    return VendorWorkSlipEntity(
      id: data['id'].toString(),
      supplierId: data['supplier_id'].toString(),
      supplierName: data['suppliers'] is Map
          ? (data['suppliers'] as Map)['name'] as String?
          : null,
      slipNumber: data['slip_number'] ?? '',
      status: WorkSlipStatusExt.fromKey(data['status']),
      sentAt: data['sent_at'] != null
          ? DateTime.parse(data['sent_at'])
          : DateTime.now(),
      expectedReturn: data['expected_return'] != null
          ? DateTime.parse(data['expected_return'])
          : null,
      returnedAt: data['returned_at'] != null
          ? DateTime.parse(data['returned_at'])
          : null,
      totalAmount: (data['total_amount'] as num?)?.toDouble() ?? 0,
      notes: data['notes'],
      items: (data['vendor_work_slip_items'] as List? ?? [])
          .map((e) => WorkSlipItem.fromMap(e))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [id, slipNumber, status, totalAmount];
}

// ─── Payroll ────────────────────────────────────────────────────────────────

/// Payslip banane se pehle ka hisab. `calculate_payroll()` isi ko bharta hai.
class PayrollCalculation extends Equatable {
  final double baseSalary;
  final double pieceEarnings;
  final double overtimeHours;
  final double overtimeAmount;
  final int presentDays;
  final int absentDays;
  final int leaveDays;
  final int halfDays;
  final double garmentsCompleted;
  final double advanceOutstanding;
  final double absentDeduction;

  const PayrollCalculation({
    this.baseSalary = 0,
    this.pieceEarnings = 0,
    this.overtimeHours = 0,
    this.overtimeAmount = 0,
    this.presentDays = 0,
    this.absentDays = 0,
    this.leaveDays = 0,
    this.halfDays = 0,
    this.garmentsCompleted = 0,
    this.advanceOutstanding = 0,
    this.absentDeduction = 0,
  });

  double get grossEarnings => baseSalary + pieceEarnings + overtimeAmount;

  double netPayable({double bonus = 0, double extraDeductions = 0, double advance = 0}) =>
      (grossEarnings + bonus - absentDeduction - extraDeductions - advance)
          .clamp(0, double.infinity)
          .toDouble();

  factory PayrollCalculation.fromMap(Map<String, dynamic> data) {
    double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;
    int int_(dynamic v) => (v as num?)?.toInt() ?? 0;

    return PayrollCalculation(
      baseSalary: num_(data['base_salary']),
      pieceEarnings: num_(data['piece_earnings']),
      overtimeHours: num_(data['overtime_hours']),
      overtimeAmount: num_(data['overtime_amount']),
      presentDays: int_(data['present_days']),
      absentDays: int_(data['absent_days']),
      leaveDays: int_(data['leave_days']),
      halfDays: int_(data['half_days']),
      garmentsCompleted: num_(data['garments_completed']),
      advanceOutstanding: num_(data['advance_outstanding']),
      absentDeduction: num_(data['absent_deduction']),
    );
  }

  @override
  List<Object?> get props =>
      [baseSalary, pieceEarnings, overtimeAmount, absentDeduction];
}

enum PayslipStatus { draft, approved, paid }

extension PayslipStatusExt on PayslipStatus {
  String get key => name;

  String get label {
    switch (this) {
      case PayslipStatus.draft:
        return 'Draft';
      case PayslipStatus.approved:
        return 'Approved';
      case PayslipStatus.paid:
        return 'Paid';
    }
  }

  static PayslipStatus fromKey(String? key) {
    switch (key) {
      case 'approved':
        return PayslipStatus.approved;
      case 'paid':
        return PayslipStatus.paid;
      default:
        return PayslipStatus.draft;
    }
  }
}

class PayslipEntity extends Equatable {
  final String id;
  final String employeeId;
  final String? employeeName;
  final String? employeeRole;
  final DateTime periodStart;
  final DateTime periodEnd;
  final double baseSalary;
  final double pieceEarnings;
  final double overtimeAmount;
  final double bonus;
  final double deductions;
  final double advanceDeducted;
  final double netPayable;
  final int presentDays;
  final int absentDays;
  final int leaveDays;
  final double overtimeHours;
  final double garmentsCompleted;
  final PayslipStatus status;
  final DateTime? paidAt;
  final String? paymentMethod;
  final String? notes;

  const PayslipEntity({
    required this.id,
    required this.employeeId,
    this.employeeName,
    this.employeeRole,
    required this.periodStart,
    required this.periodEnd,
    this.baseSalary = 0,
    this.pieceEarnings = 0,
    this.overtimeAmount = 0,
    this.bonus = 0,
    this.deductions = 0,
    this.advanceDeducted = 0,
    this.netPayable = 0,
    this.presentDays = 0,
    this.absentDays = 0,
    this.leaveDays = 0,
    this.overtimeHours = 0,
    this.garmentsCompleted = 0,
    this.status = PayslipStatus.draft,
    this.paidAt,
    this.paymentMethod,
    this.notes,
  });

  double get grossEarnings => baseSalary + pieceEarnings + overtimeAmount + bonus;

  double get totalDeductions => deductions + advanceDeducted;

  factory PayslipEntity.fromMap(Map<String, dynamic> data) {
    double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;
    int int_(dynamic v) => (v as num?)?.toInt() ?? 0;

    return PayslipEntity(
      id: data['id'].toString(),
      employeeId: data['employee_id'].toString(),
      employeeName: data['users'] is Map
          ? (data['users'] as Map)['name'] as String?
          : null,
      employeeRole: data['users'] is Map
          ? (data['users'] as Map)['role'] as String?
          : null,
      periodStart: DateTime.parse(data['period_start']),
      periodEnd: DateTime.parse(data['period_end']),
      baseSalary: num_(data['base_salary']),
      pieceEarnings: num_(data['piece_earnings']),
      overtimeAmount: num_(data['overtime_amount']),
      bonus: num_(data['bonus']),
      deductions: num_(data['deductions']),
      advanceDeducted: num_(data['advance_deducted']),
      netPayable: num_(data['net_payable']),
      presentDays: int_(data['present_days']),
      absentDays: int_(data['absent_days']),
      leaveDays: int_(data['leave_days']),
      overtimeHours: num_(data['overtime_hours']),
      garmentsCompleted: num_(data['garments_completed']),
      status: PayslipStatusExt.fromKey(data['status']),
      paidAt: data['paid_at'] != null ? DateTime.parse(data['paid_at']) : null,
      paymentMethod: data['payment_method'],
      notes: data['notes'],
    );
  }

  @override
  List<Object?> get props => [id, employeeId, periodStart, netPayable, status];
}

// ─── Performance ────────────────────────────────────────────────────────────

class WorkerPerformance extends Equatable {
  final String employeeId;
  final int totalAssignments;
  final double totalQuantity;
  final double rejectedQuantity;
  final int damageReports;
  final int completedCount;
  final int delayedCount;
  final double totalEarning;
  final double? avgHours;

  const WorkerPerformance({
    required this.employeeId,
    this.totalAssignments = 0,
    this.totalQuantity = 0,
    this.rejectedQuantity = 0,
    this.damageReports = 0,
    this.completedCount = 0,
    this.delayedCount = 0,
    this.totalEarning = 0,
    this.avgHours,
  });

  double get rejectionRate =>
      totalQuantity == 0 ? 0 : (rejectedQuantity / totalQuantity) * 100;

  double get delayRate =>
      completedCount == 0 ? 0 : (delayedCount / completedCount) * 100;

  /// 0–100 ka score: 100 se rejection, deri, aur damage ki kaat.
  ///
  /// Rejection sabse bhaari (×2) kyunke dobara kaam karna parta hai;
  /// har damage claim 5 points.
  double get productivityScore {
    if (totalAssignments == 0) return 0;
    final penalty =
        (rejectionRate * 2) + delayRate + (damageReports * 5);
    return (100 - penalty).clamp(0, 100).toDouble();
  }

  String get grade {
    final s = productivityScore;
    if (s >= 90) return 'Excellent';
    if (s >= 75) return 'Good';
    if (s >= 60) return 'Average';
    return 'Needs Improvement';
  }

  factory WorkerPerformance.fromMap(Map<String, dynamic> data) {
    double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;
    int int_(dynamic v) => (v as num?)?.toInt() ?? 0;

    return WorkerPerformance(
      employeeId: data['employee_id'].toString(),
      totalAssignments: int_(data['total_assignments']),
      totalQuantity: num_(data['total_quantity']),
      rejectedQuantity: num_(data['rejected_quantity']),
      damageReports: int_(data['damage_reports']),
      completedCount: int_(data['completed_count']),
      delayedCount: int_(data['delayed_count']),
      totalEarning: num_(data['total_earning']),
      avgHours: (data['avg_hours'] as num?)?.toDouble(),
    );
  }

  @override
  List<Object?> get props => [employeeId, totalAssignments, totalEarning];
}
