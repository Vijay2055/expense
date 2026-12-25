import 'package:expense_app/features/dashboard/data/dashboard_repository.dart';
import 'package:expense_app/features/emi/domain/emi_calculator/emi_calculation.dart';
import 'package:expense_app/features/emi/domain/entity/current_month_emi_entity.dart';

class DashboardEmi {
  final CurrentMonthEmiEntity loan;
  final double amount;
  final DateTime? dueDate;
  const DashboardEmi(this.loan, this.amount, this.dueDate);

  bool get isPaid => loan.isPaid == true;
}

class DashboardData {
  final List<DashboardEmi> emis;
  const DashboardData(this.emis);

  double get total => emis.fold(0, (sum, e) => sum + e.amount);
  double get paid =>
      emis.where((e) => e.isPaid).fold(0, (sum, e) => sum + e.amount);
  double get remaining => total - paid;
  double get progress => total == 0 ? 0 : paid / total;
}

class DashboardService {
  final DashboardRepository _repository;
  final EmiCalculator _calculator;
  const DashboardService(this._repository, this._calculator);

  Future<DashboardData> load() async {
    final result = await _repository.getThisMonth();

    return result.fold(
      ifLeft: (f) => throw Exception(f.message),
      ifRight: (loans) {
        final emis = <DashboardEmi>[];
        for (final loan in loans) {
          final number = loan.installmentNumber;
          if (number == null) continue; // nothing due this month

          final schedule = _calculator.calculateSchedule(
            principal: loan.principal,
            annualInterestRate: loan.interestRate,
            tenureMonths: loan.tenureMonths,
            startDate: DateTime.parse('${loan.startDate}'),
          );
          final due = DateTime.tryParse('${loan.dueDate}');
          emis.add(DashboardEmi(loan, schedule[number - 1].emi, due));
        }
        // pending first, then by due date
        emis.sort((a, b) {
          if (a.isPaid != b.isPaid) return a.isPaid ? 1 : -1;
          return (a.dueDate ?? DateTime(9999))
              .compareTo(b.dueDate ?? DateTime(9999));
        });
        return DashboardData(emis);
      },
    );
  }

  Future<void> markPaid(DashboardEmi emi) async {
    // same id format that insertLoan creates
    final result = await _repository
        .markPaid('${emi.loan.loanId}_${emi.loan.installmentNumber}');
    result.fold(
      ifLeft: (f) => throw Exception(f.message),
      ifRight: (_) {},
    );
  }
}