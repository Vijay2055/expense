import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/core/providers/database_provider.dart';
import 'package:expense_app/features/emi/data/models/current_month_emi_model.dart';
import 'package:expense_app/features/emi/data/models/installment_model.dart';
import 'package:expense_app/features/emi/data/models/loanModel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class EmiLocalDatasource {
  Future<void> insertLoan(LoanModel loan);
  Future<List<CurrentMonthEmiModel>> getCurrentMonthEmi();
  Future<List<InstallmentModel>> getInstallment({required String loanId});
  Future<void> setPaid({required String installmentId, required bool isPaid});
}

class EmiLocalDataSoruceImpl implements EmiLocalDatasource {
  final DatabaseHelper _helper;
  const EmiLocalDataSoruceImpl(this._helper);

  @override
  Future<void> insertLoan(LoanModel loan) async {
    final db = await _helper.database;
    final data = loan.toJson();
    final loanId = data['id'] as String;
    final startDate = DateTime.parse(data['start_date'] as String);
    final months = data['tenure_months'] as int;

    await db.transaction((txn) async {
      await txn.insert('loans', data);

      for (var i = 1; i <= months; i++) {
        await txn.insert('loan_installments', {
          'id': '${loanId}_$i',
          'loan_id': loanId,
          'installment_number': i,
          'due_date': _addMonths(startDate, i).toIso8601String(),
          'is_paid': 0, // pending
          'paid_date': null,
        });
      }
    });
  }

  // 31 Jan + 1 month gives the last day of February, not early March
  DateTime _addMonths(DateTime date, int months) {
    final lastDay = DateTime(date.year, date.month + months + 1, 0).day;
    final day = date.day > lastDay ? lastDay : date.day;
    return DateTime(date.year, date.month + months, day);
  }

  @override
  Future<void> setPaid(
      {required String installmentId, required bool isPaid}) async {
    final db = await _helper.database;
    await db.update(
      'loan_installments',
      {
        'is_paid': isPaid ? 1 : 0,
        'paid_date': isPaid ? DateTime.now().toIso8601String() : null,
      },
      where: 'id = ?',
      whereArgs: [installmentId],
    );
  }

  @override
  Future<List<CurrentMonthEmiModel>> getCurrentMonthEmi() async {
    final db = await _helper.database;
    final result = await db.rawQuery('''
      SELECT
        loans.*,
        loan_installments.id AS installment_id,
        loan_installments.installment_number,
        loan_installments.due_date,
        loan_installments.is_paid,
        loan_installments.paid_date
      FROM loans
      LEFT JOIN loan_installments
        ON loans.id = loan_installments.loan_id
        AND strftime('%Y-%m', loan_installments.due_date)
            = strftime('%Y-%m', 'now', 'localtime')
      ORDER BY loans.created_at DESC
    ''');

    return result.map((item) => CurrentMonthEmiModel.fromMap(item)).toList();
  }

  @override
  Future<List<InstallmentModel>> getInstallment(
      {required String loanId}) async {
    final db = await _helper.database;
    final rows = await db.query(
      'loan_installments',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'installment_number',
    );
    return rows.map((item) => InstallmentModel.fromMap(item)).toList();
  }
}

final emiLocalDatasourceProvider = Provider<EmiLocalDatasource>((ref) {
  return EmiLocalDataSoruceImpl(ref.watch(databaseHelperProvider));
});