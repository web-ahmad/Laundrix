import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../businesses/domain/entities/business_entity.dart';
import '../entities/workforce_entities.dart';

/// Salary slip aur payroll report ka PDF.
class PayslipService {
  const PayslipService();

  static final _monthFmt = DateFormat('MMMM yyyy');
  static final _dateFmt = DateFormat('d MMM yyyy');

  String _money(double v, String currency) =>
      '$currency ${v.toStringAsFixed(0)}';

  // ══════════════════════════════════════════════════════════════════════════
  // SALARY SLIP
  // ══════════════════════════════════════════════════════════════════════════

  Future<Uint8List> buildPayslip({
    required PayslipEntity payslip,
    required BusinessEntity business,
  }) async {
    final doc = pw.Document(title: 'Payslip ${payslip.employeeName ?? ''}');
    final currency = business.currency == 'PKR' ? 'Rs.' : business.currency;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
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
                    pw.Text('SALARY SLIP',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue800,
                        )),
                    pw.Text(_monthFmt.format(payslip.periodStart),
                        style: const pw.TextStyle(
                            fontSize: 10, color: PdfColors.grey700)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Divider(color: PdfColors.grey300),
            pw.SizedBox(height: 12),

            // Employee
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Row(
                children: [
                  _infoBlock('Employee', payslip.employeeName ?? '—'),
                  _infoBlock('Role', _roleLabel(payslip.employeeRole)),
                  _infoBlock(
                      'Period',
                      '${_dateFmt.format(payslip.periodStart)} — '
                          '${_dateFmt.format(payslip.periodEnd)}'),
                  _infoBlock('Status', payslip.status.label),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Attendance
            _sectionTitle('Attendance'),
            pw.Row(
              children: [
                _statBlock('Present', '${payslip.presentDays}'),
                _statBlock('Absent', '${payslip.absentDays}'),
                _statBlock('Leave', '${payslip.leaveDays}'),
                _statBlock('Overtime',
                    '${payslip.overtimeHours.toStringAsFixed(1)} h'),
                _statBlock('Garments',
                    payslip.garmentsCompleted.toStringAsFixed(0)),
              ],
            ),
            pw.SizedBox(height: 20),

            // Earnings vs deductions
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: _amountTable(
                    'Earnings',
                    [
                      if (payslip.baseSalary > 0)
                        ['Basic salary', _money(payslip.baseSalary, currency)],
                      if (payslip.pieceEarnings > 0)
                        [
                          'Piece rate earnings',
                          _money(payslip.pieceEarnings, currency)
                        ],
                      if (payslip.overtimeAmount > 0)
                        ['Overtime', _money(payslip.overtimeAmount, currency)],
                      if (payslip.bonus > 0)
                        ['Bonus', _money(payslip.bonus, currency)],
                    ],
                    _money(payslip.grossEarnings, currency),
                    PdfColors.green700,
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Expanded(
                  child: _amountTable(
                    'Deductions',
                    [
                      if (payslip.deductions > 0)
                        [
                          'Absence / other',
                          _money(payslip.deductions, currency)
                        ],
                      if (payslip.advanceDeducted > 0)
                        [
                          'Advance recovered',
                          _money(payslip.advanceDeducted, currency)
                        ],
                      if (payslip.totalDeductions == 0) ['None', '—'],
                    ],
                    _money(payslip.totalDeductions, currency),
                    PdfColors.red700,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 20),

            // Net
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('NET PAYABLE',
                      style: pw.TextStyle(
                          fontSize: 13, fontWeight: pw.FontWeight.bold)),
                  pw.Text(_money(payslip.netPayable, currency),
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue800,
                      )),
                ],
              ),
            ),

            if ((payslip.notes ?? '').isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Text('Notes: ${payslip.notes}',
                  style: const pw.TextStyle(fontSize: 9)),
            ],

            pw.Spacer(),

            // Signatures
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _signature('Employee signature'),
                _signature('Authorised signature'),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                'Ye computer se bana hua slip hai. '
                'Generated ${_dateFmt.format(DateTime.now())}',
                style:
                    const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _infoBlock(String label, String value) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label.toUpperCase(),
              style:
                  const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
          pw.SizedBox(height: 2),
          pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  pw.Widget _statBlock(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 8),
        padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          children: [
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.Text(label,
                style:
                    const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
          ],
        ),
      ),
    );
  }

  pw.Widget _amountTable(
      String title, List<List<String>> rows, String total, PdfColor color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        ...rows.map((r) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(r[0], style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(r[1], style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            )),
        pw.Divider(color: PdfColors.grey300),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Total',
                style: pw.TextStyle(
                    fontSize: 10, fontWeight: pw.FontWeight.bold)),
            pw.Text(total,
                style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: color)),
          ],
        ),
      ],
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

  pw.Widget _signature(String label) {
    return pw.Column(
      children: [
        pw.Container(width: 140, height: 0.8, color: PdfColors.grey600),
        pw.SizedBox(height: 4),
        pw.Text(label,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      ],
    );
  }

  String _roleLabel(String? role) {
    if (role == null) return '—';
    return role
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // MONTHLY PAYROLL REPORT
  // ══════════════════════════════════════════════════════════════════════════

  Future<Uint8List> buildPayrollReport({
    required List<PayslipEntity> payslips,
    required BusinessEntity business,
    required DateTime periodStart,
  }) async {
    final doc = pw.Document(title: 'Payroll Report');
    final currency = business.currency == 'PKR' ? 'Rs.' : business.currency;

    final totalNet = payslips.fold(0.0, (s, p) => s + p.netPayable);
    final totalPiece = payslips.fold(0.0, (s, p) => s + p.pieceEarnings);
    final totalBase = payslips.fold(0.0, (s, p) => s + p.baseSalary);
    final paid = payslips.where((p) => p.status == PayslipStatus.paid);
    final totalPaid = paid.fold(0.0, (s, p) => s + p.netPayable);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(business.name,
                  style: pw.TextStyle(
                      fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('PAYROLL REPORT',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue800,
                      )),
                  pw.Text(_monthFmt.format(periodStart),
                      style: const pw.TextStyle(
                          fontSize: 10, color: PdfColors.grey700)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          pw.Row(
            children: [
              _statBlock('Employees', '${payslips.length}'),
              _statBlock('Base salary', _money(totalBase, currency)),
              _statBlock('Piece rate', _money(totalPiece, currency)),
              _statBlock('Net payable', _money(totalNet, currency)),
              _statBlock('Already paid', _money(totalPaid, currency)),
            ],
          ),
          pw.SizedBox(height: 20),

          pw.TableHelper.fromTextArray(
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
            headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 8),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignments: {
              2: pw.Alignment.center,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
              6: pw.Alignment.centerRight,
              7: pw.Alignment.center,
            },
            headers: [
              'Employee',
              'Role',
              'Present',
              'Base',
              'Piece',
              'Deduct',
              'Net',
              'Status'
            ],
            data: payslips
                .map((p) => [
                      p.employeeName ?? '—',
                      _roleLabel(p.employeeRole),
                      '${p.presentDays}',
                      _money(p.baseSalary, currency),
                      _money(p.pieceEarnings, currency),
                      _money(p.totalDeductions, currency),
                      _money(p.netPayable, currency),
                      p.status.label,
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Text('TOTAL PAYROLL:  ',
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.Text(_money(totalNet, currency),
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  )),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ACTIONS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> printPayslip({
    required PayslipEntity payslip,
    required BusinessEntity business,
  }) async {
    await Printing.layoutPdf(
      name: 'Payslip-${payslip.employeeName ?? payslip.employeeId}',
      format: PdfPageFormat.a4,
      onLayout: (_) => buildPayslip(payslip: payslip, business: business),
    );
  }

  Future<void> sharePayslip({
    required PayslipEntity payslip,
    required BusinessEntity business,
  }) async {
    final bytes = await buildPayslip(payslip: payslip, business: business);
    final name =
        'Payslip-${payslip.employeeName ?? 'employee'}-${_monthFmt.format(payslip.periodStart)}'
            .replaceAll(' ', '-');

    final file = await _writeTemp(bytes, '$name.pdf');

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Salary slip — ${_monthFmt.format(payslip.periodStart)}',
    );
  }

  Future<void> printPayrollReport({
    required List<PayslipEntity> payslips,
    required BusinessEntity business,
    required DateTime periodStart,
  }) async {
    await Printing.layoutPdf(
      name: 'Payroll-Report',
      format: PdfPageFormat.a4,
      onLayout: (_) => buildPayrollReport(
        payslips: payslips,
        business: business,
        periodStart: periodStart,
      ),
    );
  }

  Future<File> _writeTemp(Uint8List bytes, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}

const payslipService = PayslipService();
