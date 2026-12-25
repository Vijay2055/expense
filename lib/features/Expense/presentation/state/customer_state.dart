import 'package:expense_app/features/Expense/domain/enitty/customer_summary_entity.dart';

class CustomerState {
  final String message;
  final List<CustomerSummaryEntity> customers;
  final Set<String> selectedIds;
  final bool isLoading;

  CustomerState(
      {this.message = '',
      this.customers = const [],
      this.isLoading = false,
      this.selectedIds = const {}});

      bool get isSelecting => selectedIds.isNotEmpty;

  CustomerState copyWith(
      {String? message,
      bool? isLoading,
      Set<String>? selectedIds,
      List<CustomerSummaryEntity>? customers}) {
    return CustomerState(
        customers: customers ?? this.customers,
        isLoading: isLoading ?? this.isLoading,
        selectedIds: selectedIds ?? this.selectedIds,
        message: message ?? this.message);
  }
}
