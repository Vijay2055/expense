import 'package:dart_either/dart_either.dart';
import 'package:expense_app/core/error/failures.dart';
import 'package:expense_app/features/Expense/domain/enitty/expense_entity.dart';
import 'package:expense_app/features/Expense/domain/repository/customer_repository.dart';

class UpdateExpenseUsecase {
  final CustomerRepository _repository;
  const UpdateExpenseUsecase(this._repository);
  Future<Either<Failure, void>> call(ExpenseEntity expense) {
    return _repository.updateExpensee(expense);
  }
}
