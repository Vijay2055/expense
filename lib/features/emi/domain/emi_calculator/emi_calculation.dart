import 'package:expense_app/features/emi/domain/entity/emi_calcuation_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Adds months, keeping 31 Jan + 1 month inside February.
DateTime addMonths(DateTime date, int months) {
  final lastDay = DateTime(date.year, date.month + months + 1, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;
  return DateTime(date.year, date.month + months, day);
}

int _daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

class EmiCalculator {
  List<EmiCalculationEntity> calculateSchedule({
    required double principal,
    required double annualInterestRate,
    required int tenureMonths,
    required DateTime startDate,
  }) {
    if (principal <= 0 || annualInterestRate < 0 || tenureMonths <= 0) {
      throw ArgumentError('Invalid loan details.');
    }

    // same principal every month, in whole rupees
    final monthlyPrincipal = (principal / tenureMonths).round().toDouble();

    var balance = principal;
    var previousDate = startDate;
    final schedule = <EmiCalculationEntity>[];

    for (var i = 1; i <= tenureMonths; i++) {
      final dueDate = addMonths(startDate, i);
      final days = _daysBetween(previousDate, dueDate);

      // interest on the remaining balance for the actual days
      final interest =
          (balance * annualInterestRate * days / 36500).round().toDouble();

      // the last month clears what is left
      final principalPaid = i == tenureMonths || monthlyPrincipal > balance
          ? balance
          : monthlyPrincipal;

      balance -= principalPaid;

      schedule.add(
        EmiCalculationEntity(
          installmentNumber: i,
          emi: principalPaid + interest,
          principalAmount: principalPaid,
          interestAmount: interest,
          remainingBalance: balance,
        ),
      );
      previousDate = dueDate;
    }

    return schedule;
  }
}

final emiCalculationProvider = Provider<EmiCalculator>((ref) {
  return EmiCalculator();
});
