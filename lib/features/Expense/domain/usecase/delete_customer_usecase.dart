import 'package:dart_either/dart_either.dart';
import 'package:expense_app/core/error/failures.dart';
import 'package:expense_app/features/Expense/domain/repository/customer_repository.dart';

class DeleteCustomerUsecase {
  final CustomerRepository _repository;
  DeleteCustomerUsecase(this._repository);
  Future<Either<Failure, void>> call(List<String> ids) {
    return _repository.deleteCustomer(ids);
  }
}
