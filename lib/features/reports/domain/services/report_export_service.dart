import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../businesses/domain/entities/business_entity.dart';
import '../entities/report_models.dart';

/// Koi bhi [ReportResult] ko PDF ya CSV bana deta hai.
///
/// Report-specific kuch nahi hai yahan — columns aur rows jo bhi hon,
/// output ban jata hai. Nayi report add karne pe export khud kaam karta hai.
class ReportExportService {
  const ReportExportService();

  static final _dateFmt = DateFormat('d MMM yyyy');
  static final _fileFmt = DateFormat('yyyy-MM-dd');

  // ══════════════════════════════════════════════════════════════════════════
  // PDF
  // ══════════════════════════════════════════════════════════════════════════

  Future<Uint8List> buildPdf({
    required ReportResult report,
    required BusinessEntity business,
  }) async {
    final doc = pw.Document(title: report.title);

    // Bohot ziyada columns hon to landscape behtar hai.
    final landscape = report.columns.length > 5;

    doc.addPage(
      pw.MultiPage(
        pageFormat: landscape
            ? PdfPageFormat.a4.landscape
            : PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          _header(report, business),
          pw.SizedBox(height: 18),
          if (report.metrics.isNotEmpty) ...[
            _metricsRow(report),
            pw.SizedBox(height: 18),
          ],
          _table(report),
          if (report.note != null) ...[
            pw.SizedBox(height: 12),
            pw.Text(report.note!,
                style: const pw.TextStyle(
                    fontSize: 8, color: PdfColors.grey600)),
          ],
        ],
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Generated ${_dateFmt.format(DateTime.now())}',
                style: const pw.TextStyle(
                    fontSize: 8, color: PdfColors.grey600)),
            pw.Text('Page ${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(
                    fontSize: 8, color: PdfColors.grey600)),
          ],
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _header(ReportResult report, BusinessEntity business) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(business.name,
                    style: pw.TextStyle(
                        fontSize: 18, fontWeight: pw.FontWeight.bold)),
                if ((business.address ?? '').isNotEmpty)
                  pw.Text(business.address!,
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey700)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(report.title.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue800,
                    )),
                pw.Text(report.periodLabel,
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(color: PdfColors.grey400, height: 1),
      ],
    );
  }

  pw.Widget _metricsRow(ReportResult report) {
    return pw.Row(
      children: report.metrics.map((m) {
        return pw.Expanded(
          child: pw.Container(
            margin: const pw.EdgeInsets.only(right: 8),
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(m.label.toUpperCase(),
                    style: const pw.TextStyle(
                        fontSize: 7, color: PdfColors.grey600)),
                pw.SizedBox(height: 2),
                pw.Text(formatCell(m.value, m.kind),
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  pw.Widget _table(ReportResult report) {
    if (report.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(24),
        alignment: pw.Alignment.center,
        child: pw.Text('Is arse mein koi data nahi',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
      );
    }

    // Number columns dayen taraf.
    final alignments = <int, pw.Alignment>{};
    for (var i = 0; i < report.columns.length; i++) {
      alignments[i] = report.columns[i].isNumeric
          ? pw.Alignment.centerRight
          : pw.Alignment.centerLeft;
    }

    return pw.TableHelper.fromTextArray(
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: 8,
      ),
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellHeight: 18,
      cellAlignments: alignments,
      headers: report.columns.map((c) => c.label).toList(),
      data: report.rows
          .map((row) => List.generate(
                report.columns.length,
                (i) => i < row.length
                    ? formatCell(row[i], report.columns[i].kind)
                    : '',
              ))
          .toList(),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CSV
  // ══════════════════════════════════════════════════════════════════════════

  String buildCsv(ReportResult report) {
    // Comma, quote ya newline wale fields ko quote karna zaroori hai.
    String esc(Object? value) {
      final s = value?.toString() ?? '';
      if (s.contains(',') || s.contains('"') || s.contains('\n')) {
        return '"${s.replaceAll('"', '""')}"';
      }
      return s;
    }

    String line(List<Object?> cells) => cells.map(esc).join(',');

    final buffer = StringBuffer()
      ..writeln(line([report.title]))
      ..writeln(line([report.periodLabel]))
      ..writeln();

    if (report.metrics.isNotEmpty) {
      buffer.writeln(line(['Summary']));
      for (final m in report.metrics) {
        buffer.writeln(line([m.label, m.value]));
      }
      buffer.writeln();
    }

    buffer.writeln(line(report.columns.map((c) => c.label).toList()));

    for (final row in report.rows) {
      // Raw values likhte hain — Excel khud format kar lega.
      buffer.writeln(line(row));
    }

    if (report.note != null) {
      buffer
        ..writeln()
        ..writeln(line([report.note]));
    }

    return buffer.toString();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Actions
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> printReport({
    required ReportResult report,
    required BusinessEntity business,
  }) async {
    await Printing.layoutPdf(
      name: _fileName(report),
      format: report.columns.length > 5
          ? PdfPageFormat.a4.landscape
          : PdfPageFormat.a4,
      onLayout: (_) => buildPdf(report: report, business: business),
    );
  }

  Future<void> sharePdf({
    required ReportResult report,
    required BusinessEntity business,
  }) async {
    final bytes = await buildPdf(report: report, business: business);
    final file = await _writeTemp(bytes, '${_fileName(report)}.pdf');

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: '${report.title} — ${business.name}',
    );
  }

  Future<void> shareCsv(ReportResult report) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${_fileName(report)}.csv');
    await file.writeAsString(buildCsv(report), flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: '${report.title} (CSV)',
    );
  }

  String _fileName(ReportResult report) {
    final base = report.title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
    final stamp = report.from != null
        ? _fileFmt.format(report.from!)
        : _fileFmt.format(DateTime.now());
    return '$base-$stamp';
  }

  Future<File> _writeTemp(Uint8List bytes, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}

const reportExportService = ReportExportService();
