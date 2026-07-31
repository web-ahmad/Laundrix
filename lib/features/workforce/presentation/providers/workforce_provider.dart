import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/workforce_entities.dart';

final _dateOnly = DateFormat('yyyy-MM-dd');

// ═══════════════════════════════════════════════════════════════════════════
// ATTENDANCE
// ═══════════════════════════════════════════════════════════════════════════

class AttendanceRepository {
  AttendanceRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  Future<List<AttendanceEntity>> forDate(DateTime date) async {
    final data = await _client
        .from('attendance')
        .select('*, users(name)')
        .eq('business_id', _businessId)
        .eq('date', _dateOnly.format(date));

    return (data as List).map((e) => AttendanceEntity.fromMap(e)).toList();
  }

  Future<List<AttendanceEntity>> forEmployee(
      String employeeId, DateTime from, DateTime to) async {
    final data = await _client
        .from('attendance')
        .select()
        .eq('employee_id', employeeId)
        .gte('date', _dateOnly.format(from))
        .lte('date', _dateOnly.format(to))
        .order('date', ascending: false);

    return (data as List).map((e) => AttendanceEntity.fromMap(e)).toList();
  }

  /// Hazri lagata ya badalta hai. Ek din ki ek hi row hoti hai, is liye upsert.
  Future<String?> mark({
    required String employeeId,
    required DateTime date,
    required AttendanceStatus status,
    double overtimeHours = 0,
    String? note,
  }) async {
    try {
      await _client.from('attendance').upsert({
        'business_id': _businessId,
        'branch_id': _ref.read(currentBranchIdProvider),
        'employee_id': employeeId,
        'date': _dateOnly.format(date),
        'status': status.key,
        'overtime_hours': overtimeHours,
        'note': note,
        'marked_by': _ref.read(currentUserProvider)?.id,
      }, onConflict: 'employee_id,date');
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final attendanceRepositoryProvider =
    Provider<AttendanceRepository>(AttendanceRepository.new);

/// Kis din ki hazri dikhani hai.
final attendanceDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final attendanceForDateProvider =
    FutureProvider<List<AttendanceEntity>>((ref) {
  final date = ref.watch(attendanceDateProvider);
  return ref.watch(attendanceRepositoryProvider).forDate(date);
});

// ═══════════════════════════════════════════════════════════════════════════
// PIECE RATES
// ═══════════════════════════════════════════════════════════════════════════

class PieceRateRepository {
  PieceRateRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  Future<List<PieceRateEntity>> list() async {
    final data = await _client
        .from('piece_rates')
        .select('*, users(name)')
        .eq('business_id', _businessId)
        .eq('is_active', true)
        .order('garment_category');

    return (data as List).map((e) => PieceRateEntity.fromMap(e)).toList();
  }

  Future<String?> upsertRate({
    required String garmentCategory,
    required String workType,
    required double rate,
    String? employeeId,
  }) async {
    try {
      await _client.from('piece_rates').upsert({
        'business_id': _businessId,
        'employee_id': employeeId,
        'garment_category': garmentCategory,
        'work_type': workType,
        'rate': rate,
        'is_active': true,
      }, onConflict: 'business_id,employee_id,garment_category,work_type');
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _client.from('piece_rates').delete().eq('id', id);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Kisi kaam ka rate — pehle worker ka apna, warna business ka default.
  Future<double> resolveRate({
    required String garmentCategory,
    required String workType,
    String? employeeId,
  }) async {
    final rates = await list();

    if (employeeId != null) {
      final own = rates.where((r) =>
          r.employeeId == employeeId &&
          r.garmentCategory == garmentCategory &&
          r.workType == workType);
      if (own.isNotEmpty) return own.first.rate;
    }

    final fallback = rates.where((r) =>
        r.isDefault &&
        r.garmentCategory == garmentCategory &&
        r.workType == workType);

    return fallback.isNotEmpty ? fallback.first.rate : 0;
  }
}

final pieceRateRepositoryProvider =
    Provider<PieceRateRepository>(PieceRateRepository.new);

final pieceRateListProvider = FutureProvider<List<PieceRateEntity>>((ref) {
  return ref.watch(pieceRateRepositoryProvider).list();
});

// ═══════════════════════════════════════════════════════════════════════════
// WORK ASSIGNMENTS
// ═══════════════════════════════════════════════════════════════════════════

class WorkAssignmentRepository {
  WorkAssignmentRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  static const _select =
      '*, users(name), suppliers(name), orders(order_number)';

  Future<List<WorkAssignmentEntity>> list({
    String? employeeId,
    String? orderId,
    AssignmentStatus? status,
  }) async {
    var query =
        _client.from('work_assignments').select(_select).eq('business_id', _businessId);

    if (employeeId != null) query = query.eq('employee_id', employeeId);
    if (orderId != null) query = query.eq('order_id', orderId);
    if (status != null) query = query.eq('status', status.key);

    final branch = _ref.read(scopedBranchIdProvider);
    if (branch != null) query = query.eq('branch_id', branch);

    final data = await query.order('created_at', ascending: false).limit(200);
    return (data as List).map((e) => WorkAssignmentEntity.fromMap(e)).toList();
  }

  /// Kaam assign karna. Rate ab snapshot ho jata hai — baad mein rate list
  /// badalne se ye assignment ki kamai nahi badlegi.
  Future<String?> assign({
    String? orderId,
    String? employeeId,
    String? supplierId,
    required String garmentCategory,
    required String workType,
    required double quantity,
    double? rate,
    DateTime? expectedCompletion,
    String? remarks,
  }) async {
    if (employeeId == null && supplierId == null) {
      return 'Worker ya vendor chunein';
    }
    if (quantity <= 0) return 'Quantity likhein';

    try {
      final resolvedRate = rate ??
          await _ref.read(pieceRateRepositoryProvider).resolveRate(
                garmentCategory: garmentCategory,
                workType: workType,
                employeeId: employeeId,
              );

      await _client.from('work_assignments').insert({
        'business_id': _businessId,
        'branch_id': _ref.read(currentBranchIdProvider),
        'order_id': orderId,
        'employee_id': employeeId,
        'supplier_id': supplierId,
        'assigned_by': _ref.read(currentUserProvider)?.id,
        'garment_category': garmentCategory,
        'work_type': workType,
        'quantity': quantity,
        'rate': resolvedRate,
        'status': 'assigned',
        'expected_completion': expectedCompletion?.toIso8601String(),
        'remarks': remarks,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> start(String assignmentId) async {
    try {
      await _client.from('work_assignments').update({
        'status': 'in_progress',
        'started_at': DateTime.now().toIso8601String(),
      }).eq('id', assignmentId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Kaam mukammal. Rejected quantity ki kamai nahi banti (DB trigger).
  Future<String?> complete(
    String assignmentId, {
    double rejectedQuantity = 0,
    bool damageReported = false,
    String? remarks,
  }) async {
    try {
      await _client.from('work_assignments').update({
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
        'rejected_quantity': rejectedQuantity,
        'damage_reported': damageReported,
        'remarks': remarks,
      }).eq('id', assignmentId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> cancel(String assignmentId) async {
    try {
      await _client
          .from('work_assignments')
          .update({'status': 'cancelled'}).eq('id', assignmentId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final workAssignmentRepositoryProvider =
    Provider<WorkAssignmentRepository>(WorkAssignmentRepository.new);

final workAssignmentListProvider =
    FutureProvider<List<WorkAssignmentEntity>>((ref) {
  return ref.watch(workAssignmentRepositoryProvider).list();
});

final orderAssignmentsProvider =
    FutureProvider.family<List<WorkAssignmentEntity>, String>((ref, orderId) {
  return ref.watch(workAssignmentRepositoryProvider).list(orderId: orderId);
});

final employeeAssignmentsProvider =
    FutureProvider.family<List<WorkAssignmentEntity>, String>((ref, employeeId) {
  return ref
      .watch(workAssignmentRepositoryProvider)
      .list(employeeId: employeeId);
});

// ═══════════════════════════════════════════════════════════════════════════
// PAYROLL
// ═══════════════════════════════════════════════════════════════════════════

/// Payroll ka arsa — default mojooda mahina.
final payrollPeriodProvider = StateProvider<(DateTime, DateTime)>((ref) {
  final now = DateTime.now();
  return (
    DateTime(now.year, now.month, 1),
    DateTime(now.year, now.month + 1, 0),
  );
});

class PayrollRepository {
  PayrollRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  /// DB function se hisab. Preview aur payslip dono yahi use karte hain,
  /// is liye numbers kabhi alag nahi hote.
  Future<PayrollCalculation> calculate(
      String employeeId, DateTime from, DateTime to) async {
    try {
      final data = await _client.rpc('calculate_payroll', params: {
        'p_employee_id': employeeId,
        'p_from': _dateOnly.format(from),
        'p_to': _dateOnly.format(to),
      });

      if (data is List && data.isNotEmpty) {
        return PayrollCalculation.fromMap(data.first as Map<String, dynamic>);
      }
      return const PayrollCalculation();
    } catch (_) {
      return const PayrollCalculation();
    }
  }

  Future<List<PayslipEntity>> listPayslips(DateTime from, DateTime to) async {
    final data = await _client
        .from('payslips')
        .select('*, users(name, role)')
        .eq('business_id', _businessId)
        .eq('period_start', _dateOnly.format(from))
        .order('created_at', ascending: false);

    return (data as List).map((e) => PayslipEntity.fromMap(e)).toList();
  }

  /// Payslip banata ya update karta hai (draft).
  Future<String?> generatePayslip({
    required String employeeId,
    required DateTime from,
    required DateTime to,
    double bonus = 0,
    double extraDeductions = 0,
    double advanceDeducted = 0,
    String? notes,
  }) async {
    try {
      final calc = await calculate(employeeId, from, to);

      final net = calc.netPayable(
        bonus: bonus,
        extraDeductions: extraDeductions,
        advance: advanceDeducted,
      );

      await _client.from('payslips').upsert({
        'business_id': _businessId,
        'branch_id': _ref.read(currentBranchIdProvider),
        'employee_id': employeeId,
        'period_start': _dateOnly.format(from),
        'period_end': _dateOnly.format(to),
        'base_salary': calc.baseSalary,
        'piece_earnings': calc.pieceEarnings,
        'overtime_amount': calc.overtimeAmount,
        'bonus': bonus,
        // Ghair haazri ki kaat + jo manual daali gayi.
        'deductions': calc.absentDeduction + extraDeductions,
        'advance_deducted': advanceDeducted,
        'net_payable': net,
        'present_days': calc.presentDays,
        'absent_days': calc.absentDays,
        'leave_days': calc.leaveDays,
        'overtime_hours': calc.overtimeHours,
        'garments_completed': calc.garmentsCompleted,
        'status': 'draft',
        'notes': notes,
        'created_by': _ref.read(currentUserProvider)?.id,
      }, onConflict: 'employee_id,period_start,period_end');

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Paid mark karta hai — DB trigger salary ko expense bhi bana deta hai.
  Future<String?> markPaid(String payslipId, {String method = 'Cash'}) async {
    try {
      await _client.from('payslips').update({
        'status': 'paid',
        'paid_at': DateTime.now().toIso8601String(),
        'payment_method': method,
      }).eq('id', payslipId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deletePayslip(String payslipId) async {
    try {
      await _client.from('payslips').delete().eq('id', payslipId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Advances ────────────────────────────────────────────────────────────

  Future<String?> giveAdvance({
    required String employeeId,
    required double amount,
    String? note,
  }) async {
    if (amount <= 0) return 'Amount likhein';

    try {
      await _client.from('salary_advances').insert({
        'business_id': _businessId,
        'employee_id': employeeId,
        'amount': amount,
        'note': note,
        'created_by': _ref.read(currentUserProvider)?.id,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Performance ─────────────────────────────────────────────────────────

  Future<Map<String, WorkerPerformance>> performance() async {
    try {
      final data = await _client
          .from('worker_performance')
          .select()
          .eq('business_id', _businessId);

      return {
        for (final row in data as List)
          row['employee_id'].toString():
              WorkerPerformance.fromMap(row as Map<String, dynamic>),
      };
    } catch (_) {
      return {};
    }
  }
}

final payrollRepositoryProvider =
    Provider<PayrollRepository>(PayrollRepository.new);

final payslipListProvider = FutureProvider<List<PayslipEntity>>((ref) {
  final (from, to) = ref.watch(payrollPeriodProvider);
  return ref.watch(payrollRepositoryProvider).listPayslips(from, to);
});

final workerPerformanceProvider =
    FutureProvider<Map<String, WorkerPerformance>>((ref) {
  return ref.watch(payrollRepositoryProvider).performance();
});

/// Ek employee ka mojooda arse ka hisab.
final payrollCalculationProvider =
    FutureProvider.family<PayrollCalculation, String>((ref, employeeId) {
  final (from, to) = ref.watch(payrollPeriodProvider);
  return ref.watch(payrollRepositoryProvider).calculate(employeeId, from, to);
});
