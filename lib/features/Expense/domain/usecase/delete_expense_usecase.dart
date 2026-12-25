import 'package:dart_either/dart_either.dart';
import 'package:expense_app/core/error/failures.dart';
import 'package:expense_app/features/Expense/domain/repository/customer_repository.dart';

class DeleteExpenseUsecase {
  final CustomerRepository _repository;
  DeleteExpenseUsecase(this._repository);
  Future<Either<Failure, void>> call(String id) {
    return _repository.deleteExpense(id);
  }
}
