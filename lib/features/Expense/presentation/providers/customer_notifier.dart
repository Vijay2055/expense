import 'package:expense_app/features/Expense/presentation/state/customer_state.dart';
import 'package:expense_app/features/Expense/providers/usecase_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CustomerNotifier extends Notifier<CustomerState> {
  String? _searchName;
  DateTime? _searchDate;
  @override
  CustomerState build() {
    Future.microtask(() {
      loadCustomers();
    });
    // ref.read(getCustomerUseCaseProvider)();

    return CustomerState();
  }

  Future<void> loadCustomers() async {
    state = state.copyWith(isLoading: true, message: '');

    final result = await ref.read(getCustomerUseCaseProvider)(
        date: _searchDate, name: _searchName);
    result.fold(ifLeft: (failure) {
      state = state.copyWith(isLoading: false, message: failure.message);
    }, ifRight: (data) {
      state = state.copyWith(isLoading: false, customers: data, message: "");
    });
  }

  Future<void> searchCustomer(String value) async {
    _searchName = value.trim().isEmpty ? null : value.trim();
    state = state.copyWith(selectedIds: {});

    await loadCustomers();
  }

  void toggleSelection(String id) {
    final ids = {...state.selectedIds};
    if (!ids.remove(id)) ids.add(id);
    state = state.copyWith(selectedIds: ids);
  }

  void clearSelection() {
    state = state.copyWith(selectedIds: {});
  }

  void selectAll() {
    state = state.copyWith(
      selectedIds: state.customers.map((c) => c.id).toSet(),
    );
  }

  Future<bool> deleteSelected() async {
    final ids = state.selectedIds.toList();
    if (ids.isEmpty) return true;

    final result = await ref.read(deleteCustomerUseCaseProvider)(ids);

    final success = result.fold(
      ifLeft: (failure) {
        state = state.copyWith(message: failure.message);
        return false;
      },
      ifRight: (_) => true,
    );

    if (success) {
      state = state.copyWith(selectedIds: {});
      await loadCustomers();
    }
    return success;
  }
}

final customerListProvider =
    NotifierProvider<CustomerNotifier, CustomerState>(CustomerNotifier.new);
