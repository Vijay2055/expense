import 'package:expense_app/features/emi/data/repository/emi_repostitory_iml.dart';
import 'package:expense_app/features/emi/domain/entity/current_month_emi_entity.dart';
import 'package:expense_app/features/emi/presentation/applications/providers/intallment_notifier.dart';
import 'package:expense_app/features/emi/presentation/widgets/emi_pdf_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entity/installment_result_entity.dart';

class InstallmentScreen extends ConsumerStatefulWidget {
  final CurrentMonthEmiEntity loan;

  const InstallmentScreen({
    super.key,
    required this.loan,
  });

  @override
  ConsumerState<InstallmentScreen> createState() => _InstallmentScreenState();
}

class _InstallmentScreenState extends ConsumerState<InstallmentScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  void _load() {
    if (!mounted) return;
    ref.read(installmentProvider.notifier).loadInstallment(
        loandId: widget.loan.loanId,
        annualIntr: widget.loan.interestRate,
        principal: widget.loan.principal,
        tenureMonth: widget.loan.tenureMonths,
        startDate: widget.loan.startDate);
  }

  Future<void> _pay(InstallmentResultEntity installment) async {
    final result = await ref.read(emiRepositoryProvider).setPaid(
          // same id format that insertLoan creates
          installmentId:
              '${widget.loan.loanId}_${installment.installmentNumber}',
          isPaid: true,
        );
    if (!mounted) return;

    result.fold(
      ifLeft: (failure) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failure.message))),
      ifRight: (_) => _load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final installments = ref.watch(installmentProvider).data;

    return Scaffold(
      appBar: AppBar(
        title: const Text('EMI Schedule'),
        actions: [
          EmiPdfButton(loan: widget.loan, installments: installments),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLoanDetail(),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                child: installments.isEmpty
                    ? _buildEmptyState(context)
                    : _buildTable(context, installments),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoanDetail() {
    return Card(
      margin: const EdgeInsets.all(12),
      child: ListTile(
        leading: const Icon(Icons.account_balance_rounded),
        title: Text(
          widget.loan.bankName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Principal: ${_formatMoney(widget.loan.principal)}\n'
          'Interest rate: ${widget.loan.interestRate}% per year\n'
          'Time: ${widget.loan.tenureMonths} months',
        ),
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    List<InstallmentResultEntity> installments,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DataTable(
      showCheckboxColumn: false,
      columnSpacing: 24,
      horizontalMargin: 16,
      headingRowHeight: 48,
      dataRowMinHeight: 58,
      dataRowMaxHeight: 64,
      headingRowColor: WidgetStatePropertyAll(
        colorScheme.surfaceContainerHighest,
      ),
      headingTextStyle: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      dataTextStyle: theme.textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
      ),
      columns: const [
        DataColumn(label: Text('#')),
        DataColumn(label: Text('Due Date')),
        DataColumn(numeric: true, label: Text('EMI')),
        DataColumn(numeric: true, label: Text('Principal')),
        DataColumn(numeric: true, label: Text('Interest')),
        DataColumn(numeric: true, label: Text('Balance')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Action')),
      ],
      rows: [
        for (final item in installments)
          DataRow(
            cells: [
              DataCell(Text('${item.installmentNumber}')),
              DataCell(Text(_formatDate(item.dueDate))),
              DataCell(Text(_formatMoney(item.emi))),
              DataCell(Text(_formatMoney(item.principalAmount))),
              DataCell(Text(_formatMoney(item.interestAmount))),
              DataCell(Text(_formatMoney(item.remainingAmount))),
              DataCell(_buildStatus(context, item.isPaid)),
              DataCell(_buildAction(context, item)),
            ],
          ),
        _totalRow(installments),
      ],
    );
  }

  DataRow _totalRow(List<InstallmentResultEntity> items) {
    var emi = 0.0, principal = 0.0, interest = 0.0;
    for (final item in items) {
      emi += item.emi;
      principal += item.principalAmount;
      interest += item.interestAmount;
    }

    DataCell bold(String text) => DataCell(
          Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
        );

    return DataRow(
      cells: [
        bold(''),
        bold('Total'),
        bold(_formatMoney(emi)),
        bold(_formatMoney(principal)),
        bold(_formatMoney(interest)),
        bold(''),
        bold(''),
        bold(''),
      ],
    );
  }

  Widget _buildStatus(BuildContext context, bool isPaid) {
    final colorScheme = Theme.of(context).colorScheme;
    final background = isPaid
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest;
    final foreground =
        isPaid ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPaid ? Icons.check_circle_outline : Icons.schedule_outlined,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 5),
          Text(
            isPaid ? 'Paid' : 'Pending',
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAction(
    BuildContext context,
    InstallmentResultEntity installment,
  ) {
    if (installment.isPaid) {
      return Icon(
        Icons.check_circle,
        size: 22,
        color: Theme.of(context).colorScheme.primary,
      );
    }

    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        visualDensity: VisualDensity.compact,
      ),
      // no due date means no saved row to update
      onPressed: installment.dueDate == null
          ? null
          : () => _showPaymentDialog(context, installment),
      child: const Text('Pay'),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.receipt_long_outlined,
          size: 56,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text('No installments found', style: theme.textTheme.titleMedium),
      ],
    );
  }

  void _showPaymentDialog(
    BuildContext context,
    InstallmentResultEntity installment,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Payment'),
          content: Text(
            'Installment #${installment.installmentNumber}\n'
            'EMI: ${_formatMoney(installment.emi)}\n'
            'Due Date: ${_formatDate(installment.dueDate)}\n\n'
            'Do you want to mark this installment as paid?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _pay(installment);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  String _formatMoney(double? value) {
    if (value == null) return '-';
    return '₹${value.toStringAsFixed(2)}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
