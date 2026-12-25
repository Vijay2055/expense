import 'dart:typed_data';

import 'package:expense_app/features/Expense/domain/enitty/expense_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

enum _PdfAction { print, download, share }

class CustomerPdfButton extends StatefulWidget {
  final String name;
  final String phone;
  final String address;
  final double totalReceived;
  final double totalGiven;
  final List<ExpenseEntity> expenses;

  const CustomerPdfButton({
    super.key,
    required this.name,
    required this.phone,
    required this.address,
    required this.totalReceived,
    required this.totalGiven,
    required this.expenses,
  });

  @override
  State<CustomerPdfButton> createState() => _CustomerPdfButtonState();
}

class _CustomerPdfButtonState extends State<CustomerPdfButton> {
  bool _busy = false;

  String get _fileName {
    final safe = widget.name.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    return 'Statement_$safe.pdf';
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
              option(Icons.share_outlined, 'Share PDF', _PdfAction.share),
              option(Icons.download_outlined, 'Download PDF', _PdfAction.download),
              option(Icons.print_outlined, 'Print', _PdfAction.print),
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

  // Same number format as the screen.
  String _money(num value) {
    final parts = value.abs().toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '$whole.${parts[1]}';
  }

  DateTime? _parse(dynamic value) =>
      value is DateTime ? value : DateTime.tryParse('$value');

  String _date(dynamic value) {
    final d = _parse(value);
    if (d == null) return '$value';
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<Uint8List> _buildPdf() async {
    // Fonts for English and Nepali/Hindi text (downloaded on first use).
    pw.ThemeData? theme;
    try {
      theme = pw.ThemeData.withFont(
        base: await PdfGoogleFonts.notoSansRegular(),
        bold: await PdfGoogleFonts.notoSansBold(),
        fontFallback: [await PdfGoogleFonts.notoSansDevanagariRegular()],
      );
    } catch (_) {} // offline: use the built-in font

    // Oldest first, so the running balance reads top to bottom.
    final items = [...widget.expenses]..sort((a, b) =>
        (_parse(a.date) ?? DateTime(0))
            .compareTo(_parse(b.date) ?? DateTime(0)));

    var running = 0.0;
    final rows = <List<String>>[];
    for (final e in items) {
      final received = '${e.type}'.toLowerCase().contains('take');
      final amount = e.amount.toDouble();
      running += received ? -amount : amount;
      final note = '${e.note ?? ''}'.trim();
      rows.add([
        _date(e.date),
        note.isEmpty ? (received ? 'Received' : 'Given') : note,
        received ? _money(amount) : '',
        received ? '' : _money(amount),
        '${_money(running)} ${running >= 0 ? 'Due' : 'Adv'}',
      ]);
    }

    final balance = widget.totalGiven - widget.totalReceived;

    pw.Widget summary(String label, double value, PdfColor color) =>
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(label,
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
                pw.SizedBox(height: 3),
                pw.Text(_money(value),
                    style: pw.TextStyle(
                        fontSize: 14,
                        color: color,
                        fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        );

    final doc = pw.Document(theme: theme);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages: 200,
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
        build: (_) => [
          pw.Text('Account Statement',
              style:
                  pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text(widget.name,
              style:
                  pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          if (widget.phone.isNotEmpty) pw.Text('Phone: ${widget.phone}'),
          if (widget.address.isNotEmpty) pw.Text('Address: ${widget.address}'),
          pw.Text('Generated on ${_date(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.Divider(height: 20),
          pw.Row(
            children: [
              summary('Total Received', widget.totalReceived, PdfColors.green800),
              pw.SizedBox(width: 8),
              summary('Total Given', widget.totalGiven, PdfColors.red800),
              pw.SizedBox(width: 8),
              summary(
                balance >= 0 ? 'Balance due' : 'Advance balance',
                balance,
                PdfColors.black,
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Details', 'Received', 'Given', 'Balance'],
            data: rows,
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            headerStyle:
                pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerRight,
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
            },
            columnWidths: const {
              0: pw.FlexColumnWidth(1.3),
              1: pw.FlexColumnWidth(2.6),
              2: pw.FlexColumnWidth(1.4),
              3: pw.FlexColumnWidth(1.4),
              4: pw.FlexColumnWidth(1.8),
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
      tooltip: 'Share or download statement',
      onPressed: _busy || widget.expenses.isEmpty ? null : _openMenu,
      icon: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.picture_as_pdf_outlined),
    );
  }
}