import 'dart:typed_data';

import 'package:expense_app/features/emi/domain/entity/current_month_emi_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../domain/entity/installment_result_entity.dart';

enum _PdfAction { print, download, share }

class EmiPdfButton extends StatefulWidget {
  final CurrentMonthEmiEntity loan;
  final List<InstallmentResultEntity> installments;

  const EmiPdfButton({
    super.key,
    required this.loan,
    required this.installments,
  });

  @override
  State<EmiPdfButton> createState() => _EmiPdfButtonState();
}

class _EmiPdfButtonState extends State<EmiPdfButton> {
  bool _busy = false;

  String get _fileName {
    final bank = widget.loan.bankName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return 'EMI_Schedule_$bank.pdf';
  }

  Future<void> _openMenu() async {
    final action = await showModalBottomSheet<_PdfAction>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        Widget option(IconData icon, String text, _PdfAction value) => ListTile(
              leading: Icon(icon),
              title: Text(text),
              onTap: () => Navigator.pop(sheet, value),
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(Icons.print_outlined, 'Print', _PdfAction.print),
              option(
                  Icons.download_outlined, 'Download PDF', _PdfAction.download),
              option(Icons.share_outlined, 'Share PDF', _PdfAction.share),
            ],
          ),
        );
      },
    );
    if (action != null && mounted) await _run(action);
  }

  Future<void> _run(_PdfAction action) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size; // needed on iPad
    setState(() => _busy = true);

    try {
      final bytes = await _buildPdf();
      switch (action) {
        case _PdfAction.print:
          await Printing.layoutPdf(
            name: _fileName,
            format: PdfPageFormat.a4,
            onLayout: (_) async => bytes,
          );
        case _PdfAction.download:
          final path = await FlutterFileDialog.saveFile(
            params: SaveFileDialogParams(data: bytes, fileName: _fileName),
          );
          if (path != null) {
            messenger.showSnackBar(const SnackBar(content: Text('PDF saved')));
          }
        case _PdfAction.share:
          await Printing.sharePdf(
            bytes: bytes,
            filename: _fileName,
            bounds: origin,
          );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not create the PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List> _buildPdf() async {
    final loan = widget.loan;
    final items = widget.installments;

    // Noto Sans has the ₹ sign. It is downloaded on first use,
    // so fall back to "Rs." when that fails (for example, offline).
    pw.ThemeData? theme;
    var symbol = 'Rs. ';
    try {
      theme = pw.ThemeData.withFont(
        base: await PdfGoogleFonts.notoSansRegular(),
        bold: await PdfGoogleFonts.notoSansBold(),
      );
      symbol = '₹';
    } catch (_) {}

    // Indian digit grouping: 12,34,567.00
    String money(num value) {
      final parts = value.toStringAsFixed(2).split('.');
      final whole = parts[0].replaceAllMapped(
        RegExp(r'(\d)(?=(\d\d)+\d$)'),
        (m) => '${m[1]},',
      );
      return '$symbol$whole.${parts[1]}';
    }

    String date(DateTime? d) => d == null
        ? '-'
        : '${d.day.toString().padLeft(2, '0')}/'
            '${d.month.toString().padLeft(2, '0')}/${d.year}';

    var emi = 0.0, principal = 0.0, interest = 0.0, outstanding = 0.0;
    var paid = 0;
    for (final i in items) {
      emi += i.emi;
      principal += i.principalAmount;
      interest += i.interestAmount;
      if (i.isPaid) {
        paid++;
      } else {
        outstanding += i.principalAmount;
      }
    }

    pw.Widget info(String label, String value) => pw.SizedBox(
          width: 125,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(label,
                  style: const pw.TextStyle(
                      fontSize: 8, color: PdfColors.grey700)),
              pw.Text(value,
                  style: pw.TextStyle(
                      fontSize: 11, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        );

    final doc = pw.Document(theme: theme);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages: 100,
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
        build: (_) => [
          pw.Text('EMI Repayment Schedule',
              style:
                  pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('${loan.bankName}  |  Generated on ${date(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10)),
          pw.Divider(height: 20),
          pw.Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              info('Principal', money(loan.principal)),
              info('Interest rate', '${loan.interestRate}% per year'),
              info('Tenure', '${loan.tenureMonths} months'),
              info('Installments paid', '$paid of ${items.length}'),
              info('Total interest', money(interest)),
              info('Total payable', money(emi)),
              info('Outstanding principal', money(outstanding)),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: [
              '#',
              'Due Date',
              'EMI',
              'Principal',
              'Interest',
              'Balance',
              'Status',
            ],
            data: [
              for (final i in items)
                [
                  '${i.installmentNumber}',
                  date(i.dueDate),
                  money(i.emi),
                  money(i.principalAmount),
                  money(i.interestAmount),
                  money(i.remainingAmount),
                  i.isPaid ? 'Paid' : 'Pending',
                ],
              [
                '',
                'Total',
                money(emi),
                money(principal),
                money(interest),
                '',
                ''
              ],
            ],
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            headerStyle:
                pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerRight,
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.center,
              6: pw.Alignment.center,
            },
            columnWidths: const {
              0: pw.FlexColumnWidth(0.6),
              1: pw.FlexColumnWidth(1.4),
              2: pw.FlexColumnWidth(1.5),
              3: pw.FlexColumnWidth(1.5),
              4: pw.FlexColumnWidth(1.5),
              5: pw.FlexColumnWidth(1.7),
              6: pw.FlexColumnWidth(1),
            },
          ),
        ],
      ),
    );
    return doc.save();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Print or share',
      onPressed: _busy || widget.installments.isEmpty ? null : _openMenu,
      icon: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.print_outlined),
    );
  }
}
