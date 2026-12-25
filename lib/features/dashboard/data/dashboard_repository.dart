import 'package:dart_either/dart_either.dart';
import 'package:expense_app/core/error/failures.dart';
import 'package:expense_app/features/emi/domain/entity/current_month_emi_entity.dart';
import 'package:expense_app/features/emi/domain/repository/emi_repository.dart/emi_repository.dart';

class DashboardRepository {
  final LoanRepository _loans;
  const DashboardRepository(this._loans);

  Future<Either<Failure, List<CurrentMonthEmiEntity>>> getThisMonth() =>
      _loans.getCurrentMonthLoans();

  Future<Either<Failure, void>> markPaid(String installmentId) =>
      _loans.setPaid(installmentId: installmentId, isPaid: true);
}