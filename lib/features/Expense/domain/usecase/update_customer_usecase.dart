import 'package:dart_either/dart_either.dart';
import 'package:expense_app/core/error/failures.dart';
import 'package:expense_app/features/Expense/domain/enitty/customer_entity.dart';
import 'package:expense_app/features/Expense/domain/repository/customer_repository.dart';

class UpdateCustomerUsecase {
  final CustomerRepository _repository;
  UpdateCustomerUsecase(this._repository);
  Future<Either<Failure, void>> call(CustomerEntity customer) {
    return _repository.updateCustomer(customer);
  }
}
