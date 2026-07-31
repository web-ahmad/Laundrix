import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../businesses/domain/entities/business_entity.dart';
import '../entities/expense_entity.dart';

/// Finance ki report — PDF (print/share) aur CSV (Excel mein khulti hai).
class FinanceReportService {
  const FinanceReportService();

  static final _dateFmt = DateFormat('d MMM yyyy');

  String _money(double v, String currency) =>
      '$currency ${v.toStringAsFixed(0)}';

  // ══════════════════════════════════════════════════════════════════════════
  // PDF
  // ══════════════════════════════════════════════════════════════════════════

  Future<Uint8List> buildPdf({
    required FinanceSummary summary,
    required List<ExpenseEntity> expenses,
    required BusinessEntity business,
  }) async {
    final doc = pw.Document(title: 'Financial Report');
    final currency = business.currency == 'PKR' ? 'Rs.' : business.currency;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(business.name,
                      style: pw.TextStyle(
                          fontSize: 20, fontWeight: pw.FontWeight.bold)),
                  if ((business.address ?? '').isNotEmpty)
                    pw.Text(business.address!,
                        style: const pw.TextStyle(
                            fontSize: 9, color: PdfColors.grey700)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('FINANCIAL REPORT',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue800,
                      )),
                  pw.Text(
                    '${_dateFmt.format(summary.from)} — ${_dateFmt.format(summary.to)}',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 24),

          // KPI row
          pw.Row(
            children: [
              _kpi('Revenue', _money(summary.revenue, currency),
                  PdfColors.green700),
              _kpi('Expenses', _money(summary.expenses, currency),
                  PdfColors.red700),
              _kpi(
                  'Net Profit',
                  _money(summary.netProfit, currency),
                  summary.netProfit >= 0
                      ? PdfColors.blue800
                      : PdfColors.red700),
              _kpi('Margin', '${summary.profitMargin.toStringAsFixed(1)}%',
                  PdfColors.grey800),
            ],
          ),
          pw.SizedBox(height: 20),

          // Receivables / payables
          _sectionTitle('Outstanding'),
          pw.TableHelper.fromTextArray(
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headerStyle:
                pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignments: {1: pw.Alignment.centerRight},
            headers: ['Description', 'Amount'],
            data: [
              ['Customer dues (receivable)', _money(summary.customerDues, currency)],
              ['Vendor dues (payable)', _money(summary.vendorDues, currency)],
              ['${business.taxLabel} collected', _money(summary.taxCollected, currency)],
              ['Orders in period', '${summary.ordersCount}'],
              ['Average order value', _money(summary.averageOrderValue, currency)],
            ],
          ),
          pw.SizedBox(height: 20),

          if (summary.revenueByMethod.isNotEmpty) ...[
            _sectionTitle('Revenue by payment method'),
            pw.TableHelper.fromTextArray(
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headerStyle:
                  pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignments: {1: pw.Alignment.centerRight},
              headers: ['Method', 'Amount'],
              data: (summary.revenueByMethod.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value)))
                  .map((e) => [e.key, _money(e.value, currency)])
                  .toList(),
            ),
            pw.SizedBox(height: 20),
          ],

          if (summary.expensesByCategory.isNotEmpty) ...[
            _sectionTitle('Expenses by category'),
            pw.TableHelper.fromTextArray(
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headerStyle:
                  pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignments: {1: pw.Alignment.centerRight},
              headers: ['Category', 'Amount'],
              data: (summary.expensesByCategory.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value)))
                  .map((e) => [e.key, _money(e.value, currency)])
                  .toList(),
            ),
            pw.SizedBox(height: 20),
          ],

          if (expenses.isNotEmpty) ...[
            _sectionTitle('Expense details'),
            pw.TableHelper.fromTextArray(
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headerStyle:
                  pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellAlignments: {3: pw.Alignment.centerRight},
              headers: ['Date', 'Title', 'Category', 'Amount'],
              data: expenses
                  .map((e) => [
                        _dateFmt.format(e.expenseDate),
                        e.title,
                        e.category,
                        _money(e.amount, currency),
                      ])
                  .toList(),
            ),
          ],
        ],
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Generated ${_dateFmt.format(DateTime.now())}',
                style:
                    const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            pw.Text('Page ${context.pageNumber} / ${context.pagesCount}',
                style:
                    const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          ],
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _kpi(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 8),
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label.toUpperCase(),
                style: const pw.TextStyle(
                    fontSize: 7, color: PdfColors.grey600)),
            pw.SizedBox(height: 3),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: color)),
          ],
        ),
      ),
    );
  }

  pw.Widget _sectionTitle(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(text.toUpperCase(),
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            )),
      );

  Future<void> printReport({
    required FinanceSummary summary,
    required List<ExpenseEntity> expenses,
    required BusinessEntity business,
  }) async {
    await Printing.layoutPdf(
      name: 'Financial-Report',
      format: PdfPageFormat.a4,
      onLayout: (_) =>
          buildPdf(summary: summary, expenses: expenses, business: business),
    );
  }

  Future<void> sharePdf({
    required FinanceSummary summary,
    required List<ExpenseEntity> expenses,
    required BusinessEntity business,
  }) async {
    final bytes =
        await buildPdf(summary: summary, expenses: expenses, business: business);

    final file = await _writeTemp(
      bytes,
      'Financial-Report-${DateFormat('yyyy-MM-dd').format(summary.from)}.pdf',
    );

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Financial Report — ${business.name}',
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CSV (Excel)
  // ══════════════════════════════════════════════════════════════════════════

  /// CSV isliye ke Excel ise seedha kholta hai aur koi extra package nahi chahiye.
  String buildCsv({
    required FinanceSummary summary,
    required List<ExpenseEntity> expenses,
  }) {
    // Comma ya quote wale fields ko quote karna zaroori hai warna columns tootte hain.
    String esc(Object? value) {
      final s = value?.toString() ?? '';
      if (s.contains(',') || s.contains('"') || s.contains('\n')) {
        return '"${s.replaceAll('"', '""')}"';
      }
      return s;
    }

    String row(List<Object?> cells) => cells.map(esc).join(',');

    final buffer = StringBuffer()
      ..writeln(row(['Financial Report']))
      ..writeln(row([
        'Period',
        _dateFmt.format(summary.from),
        'to',
        _dateFmt.format(summary.to)
      ]))
      ..writeln()
      ..writeln(row(['Summary']))
      ..writeln(row(['Revenue', summary.revenue]))
      ..writeln(row(['Expenses', summary.expenses]))
      ..writeln(row(['Net Profit', summary.netProfit]))
      ..writeln(row(['Profit Margin %', summary.profitMargin.toStringAsFixed(2)]))
      ..writeln(row(['Customer Dues', summary.customerDues]))
      ..writeln(row(['Vendor Dues', summary.vendorDues]))
      ..writeln(row(['Tax Collected', summary.taxCollected]))
      ..writeln(row(['Orders', summary.ordersCount]))
      ..writeln();

    if (summary.daily.isNotEmpty) {
      buffer.writeln(row(['Daily Breakdown']));
      buffer.writeln(row(['Date', 'Revenue', 'Expenses', 'Profit']));
      for (final d in summary.daily) {
        buffer.writeln(row([
          DateFormat('yyyy-MM-dd').format(d.day),
          d.revenue,
          d.expenses,
          d.profit,
        ]));
      }
      buffer.writeln();
    }

    if (expenses.isNotEmpty) {
      buffer.writeln(row(['Expenses']));
      buffer.writeln(
          row(['Date', 'Title', 'Category', 'Payment Method', 'Amount']));
      for (final e in expenses) {
        buffer.writeln(row([
          DateFormat('yyyy-MM-dd').format(e.expenseDate),
          e.title,
          e.category,
          e.paymentMethod,
          e.amount,
        ]));
      }
    }

    return buffer.toString();
  }

  Future<void> shareCsv({
    required FinanceSummary summary,
    required List<ExpenseEntity> expenses,
  }) async {
    final csv = buildCsv(summary: summary, expenses: expenses);

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/Financial-Report-${DateFormat('yyyy-MM-dd').format(summary.from)}.csv',
    );
    await file.writeAsString(csv, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Financial Report (CSV)',
    );
  }

  Future<File> _writeTemp(Uint8List bytes, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}

const financeReportService = FinanceReportService();
