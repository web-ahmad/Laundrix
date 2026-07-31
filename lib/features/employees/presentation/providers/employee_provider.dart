import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class EmployeeListState extends Equatable {
  final List<UserEntity> employees;
  final bool isLoading;
  final String? error;

  const EmployeeListState({
    this.employees = const [],
    this.isLoading = false,
    this.error,
  });

  @override
  List<Object?> get props => [employees, isLoading, error];

  EmployeeListState copyWith({
    List<UserEntity>? employees,
    bool? isLoading,
    String? error,
  }) {
    return EmployeeListState(
      employees: employees ?? this.employees,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class EmployeeListNotifier extends StateNotifier<EmployeeListState> {
  final SupabaseClient _client;
  final Ref _ref;

  EmployeeListNotifier(this._client, this._ref) : super(const EmployeeListState()) {
    fetchEmployees();
  }

  String get _businessId => _ref.read(currentBusinessIdProvider);

  // ── Fetch all employees from Supabase ───────────────────────────────────
  Future<void> fetchEmployees() async {
    state = state.copyWith(isLoading: true);
    try {
      var query = _client.from('users').select().eq('business_id', _businessId);

      // Branch Manager sirf apne branch ka staff dekhta hai.
      final branch = _ref.read(scopedBranchIdProvider);
      if (branch != null) {
        query = query.eq('branch_id', branch);
      }

      final data = await query.order('created_at', ascending: false);

      final employees = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(employees: employees, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // ── Add Employee: create Supabase Auth + insert profile ─────────────────
  Future<String?> addEmployee(
    UserEntity employee,
    String password, {
    String employmentType = 'salary',
    double monthlySalary = 0,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      // 1. Create Supabase Auth user.
      //    Alag client is liye ke main client pe signUp karne se session
      //    switch ho jata tha — yaani employee add karte hi owner khud
      //    logout ho kar naye employee ke taur pe login ho jata tha.
      final signUpClient = SupabaseClient(
        AppConstants.supabaseUrl,
        AppConstants.supabaseAnonKey,
        authOptions: const AuthClientOptions(
          autoRefreshToken: false,
          authFlowType: AuthFlowType.implicit,
        ),
      );

      final authResponse = await signUpClient.auth.signUp(
        email: employee.email,
        password: password,
      );

      final authUid = authResponse.user?.id;

      // 2. Insert into users table
      final inserted = await _client.from('users').insert({
        'auth_uid': authUid,
        'email': employee.email,
        'name': employee.name,
        'phone': employee.phone,
        'avatar_url': employee.avatarUrl,
        'role': employee.role.key,
        'business_id': employee.businessId ?? _businessId,
        'branch_id': employee.branchId ?? _ref.read(currentBranchIdProvider),
        'is_active': employee.isActive,
        'employment_type': employmentType,
        'monthly_salary': monthlySalary,
        'created_at': employee.createdAt.toIso8601String(),
      }).select().single();

      final newEmployee = _fromMap(inserted);
      state = state.copyWith(
        employees: [newEmployee, ...state.employees],
        isLoading: false,
      );
      return null; // success — no error
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
      return e.message;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return e.toString();
    }
  }

  // ── Update Employee ─────────────────────────────────────────────────────
  Future<void> updateEmployee(UserEntity employee) async {
    try {
      await _client.from('users').update({
        'name': employee.name,
        'phone': employee.phone,
        'avatar_url': employee.avatarUrl,
        'role': employee.role.key,
        'is_active': employee.isActive,
        'branch_id': employee.branchId,
      }).eq('id', employee.id);

      final updated = state.employees.map((e) => e.id == employee.id ? employee : e).toList();
      state = state.copyWith(employees: updated);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // ── Delete Employee ─────────────────────────────────────────────────────
  Future<void> deleteEmployee(String id) async {
    try {
      await _client.from('users').delete().eq('id', id);
      state = state.copyWith(
        employees: state.employees.where((e) => e.id != id).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // ── Map Supabase row → UserEntity ───────────────────────────────────────
  UserEntity _fromMap(Map<String, dynamic> data) {
    return UserEntity(
      id: data['id'].toString(),
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      phone: data['phone'],
      avatarUrl: data['avatar_url'],
      role: UserRoleExtension.fromKey(data['role'] ?? 'washer'),
      businessId: data['business_id'],
      branchId: data['branch_id'],
      isActive: data['is_active'] ?? true,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }
}

final employeeListProvider =
    StateNotifierProvider<EmployeeListNotifier, EmployeeListState>((ref) {
  return EmployeeListNotifier(Supabase.instance.client, ref);
});
