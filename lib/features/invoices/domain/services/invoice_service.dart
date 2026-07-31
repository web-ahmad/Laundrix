import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../businesses/domain/entities/business_entity.dart';
import '../../../orders/domain/entities/order_entity.dart';

/// Order ka invoice banata hai — A4 PDF aur 80mm thermal receipt dono.
///
/// Ye class UI se bilkul alag hai taake POS, order detail, aur customer app
/// teeno ek hi invoice generate karein.
class InvoiceService {
  const InvoiceService();

  static final _dateFmt = DateFormat('d MMM yyyy, h:mm a');
  static final _dateOnlyFmt = DateFormat('d MMM yyyy');

  String _money(double amount, String currency) =>
      '$currency ${amount.toStringAsFixed(0)}';

  // ══════════════════════════════════════════════════════════════════════════
  // A4 INVOICE
  // ══════════════════════════════════════════════════════════════════════════

  Future<Uint8List> buildA4Invoice({
    required OrderEntity order,
    required BusinessEntity business,
  }) async {
    final doc = pw.Document(title: 'Invoice ${order.orderNumber}');
    final currency = business.currency == 'PKR' ? 'Rs.' : business.currency;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _a4Header(order, business),
          pw.SizedBox(height: 24),
          _a4PartyRow(order, business),
          pw.SizedBox(height: 24),
          _a4ItemsTable(order, currency),
          pw.SizedBox(height: 16),
          _a4Totals(order, business, currency),
          if (order.payments.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _a4Payments(order, currency),
          ],
          if ((order.notes ?? '').isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _a4Notes(order.notes!),
          ],
        ],
        footer: (context) => _a4Footer(business, context),
      ),
    );

    return doc.save();
  }

  pw.Widget _a4Header(OrderEntity order, BusinessEntity business) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              business.name,
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
            if ((business.address ?? '').isNotEmpty)
              pw.Text(business.address!,
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            if ((business.phone ?? '').isNotEmpty)
              pw.Text('Ph: ${business.phone}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            if ((business.email ?? '').isNotEmpty)
              pw.Text(business.email!,
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('INVOICE',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue800,
                )),
            pw.SizedBox(height: 4),
            pw.Text(order.orderNumber,
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.Text(_dateFmt.format(order.createdAt),
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 8),
            if ((order.qrCode ?? '').isNotEmpty)
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: order.qrCode!,
                width: 56,
                height: 56,
                drawText: false,
              ),
          ],
        ),
      ],
    );
  }

  pw.Widget _a4PartyRow(OrderEntity order, BusinessEntity business) {
    pw.Widget block(String title, List<String> lines) {
      return pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey600,
                )),
            pw.SizedBox(height: 4),
            ...lines.where((l) => l.trim().isNotEmpty).map(
                  (l) => pw.Text(l, style: const pw.TextStyle(fontSize: 10)),
                ),
          ],
        ),
      );
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          block('Bill To', [
            order.customerName ?? 'Walk-in Customer',
            order.customerPhone ?? '',
          ]),
          block('Service', [
            order.serviceType ?? '—',
            'Priority: ${order.priority.label}',
          ]),
          block('Delivery', [
            order.deliveryDate != null
                ? _dateOnlyFmt.format(order.deliveryDate!)
                : 'Not set',
            order.deliveryTime ?? '',
          ]),
          block('Status', [order.status.label]),
        ],
      ),
    );
  }

  pw.Widget _a4ItemsTable(OrderEntity order, String currency) {
    return pw.TableHelper.fromTextArray(
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: 9,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellHeight: 22,
      headerAlignment: pw.Alignment.centerLeft,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.center,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      headers: ['Item', 'Service', 'Qty', 'Rate', 'Amount'],
      data: order.garments
          .map((g) => [
                g.category,
                g.serviceType,
                '${g.quantity}',
                _money(g.unitPrice, currency),
                _money(g.totalPrice, currency),
              ])
          .toList(),
    );
  }

  pw.Widget _a4Totals(
      OrderEntity order, BusinessEntity business, String currency) {
    pw.Widget row(String label, String value, {bool bold = false, PdfColor? color}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label,
                style: pw.TextStyle(
                  fontSize: bold ? 12 : 10,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: color,
                )),
            pw.Text(value,
                style: pw.TextStyle(
                  fontSize: bold ? 12 : 10,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: color,
                )),
          ],
        ),
      );
    }

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.SizedBox(
          width: 240,
          child: pw.Column(
            children: [
              row('Subtotal', _money(order.subtotal, currency)),
              if (order.membershipDiscount > 0)
                row('Membership discount',
                    '- ${_money(order.membershipDiscount, currency)}',
                    color: PdfColors.green700),
              if (order.couponDiscount > 0)
                row('Coupon${order.couponCode != null ? ' (${order.couponCode})' : ''}',
                    '- ${_money(order.couponDiscount, currency)}',
                    color: PdfColors.green700),
              if (order.manualDiscount > 0)
                row('Discount', '- ${_money(order.manualDiscount, currency)}',
                    color: PdfColors.green700),
              if (order.tax > 0)
                row(
                    '${business.taxLabel}'
                    '${order.taxPercent > 0 ? ' (${order.taxPercent.toStringAsFixed(0)}%)' : ''}',
                    _money(order.tax, currency)),
              pw.Divider(),
              row('TOTAL', _money(order.totalAmount, currency), bold: true),
              row('Paid', _money(order.paidAmount, currency)),
              if (order.outstandingAmount > 0)
                row('Balance Due', _money(order.outstandingAmount, currency),
                    bold: true, color: PdfColors.red700),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _a4Payments(OrderEntity order, String currency) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('PAYMENTS',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey600,
            )),
        pw.SizedBox(height: 4),
        ...order.payments.map(
          (p) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${p.method}'
                '${p.reference != null ? ' · ${p.reference}' : ''}'
                ' · ${_dateFmt.format(p.paidAt)}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(_money(p.amount, currency),
                  style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _a4Notes(String notes) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.amber50,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('NOTES',
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey600,
              )),
          pw.SizedBox(height: 3),
          pw.Text(notes, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  pw.Widget _a4Footer(BusinessEntity business, pw.Context context) {
    return pw.Column(
      children: [
        pw.Divider(color: PdfColors.grey300),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              business.invoiceFooter ?? 'Thank you for your business!',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 80mm THERMAL RECEIPT
  // ══════════════════════════════════════════════════════════════════════════

  Future<Uint8List> buildThermalReceipt({
    required OrderEntity order,
    required BusinessEntity business,
  }) async {
    final doc = pw.Document(title: 'Receipt ${order.orderNumber}');
    final currency = business.currency == 'PKR' ? 'Rs.' : business.currency;

    // roll80 = 80mm thermal paper. Height auto-grow karta hai.
    const format = PdfPageFormat(
      80 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 4 * PdfPageFormat.mm,
    );

    pw.Widget line(String left, String right, {bool bold = false}) {
      return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(left,
                style: pw.TextStyle(
                  fontSize: bold ? 9 : 8,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                )),
          ),
          pw.Text(right,
              style: pw.TextStyle(
                fontSize: bold ? 9 : 8,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              )),
        ],
      );
    }

    pw.Widget divider() => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Divider(height: 1, thickness: 0.5, color: PdfColors.grey600),
        );

    doc.addPage(
      pw.Page(
        pageFormat: format,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Center(
              child: pw.Text(business.name,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ),
            if ((business.address ?? '').isNotEmpty)
              pw.Center(
                child: pw.Text(business.address!,
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 7)),
              ),
            if ((business.phone ?? '').isNotEmpty)
              pw.Center(
                child: pw.Text('Ph: ${business.phone}',
                    style: const pw.TextStyle(fontSize: 7)),
              ),

            divider(),

            line('Order', order.orderNumber, bold: true),
            line('Date', _dateFmt.format(order.createdAt)),
            line('Customer', order.customerName ?? 'Walk-in'),
            if ((order.customerPhone ?? '').isNotEmpty)
              line('Phone', order.customerPhone!),

            divider(),

            // Items
            ...order.garments.expand((g) => [
                  pw.Text('${g.category} · ${g.serviceType}',
                      style: const pw.TextStyle(fontSize: 8)),
                  line(
                    '  ${g.quantity} x ${_money(g.unitPrice, currency)}',
                    _money(g.totalPrice, currency),
                  ),
                ]),

            divider(),

            line('Subtotal', _money(order.subtotal, currency)),
            if (order.membershipDiscount > 0)
              line('Member disc.', '-${_money(order.membershipDiscount, currency)}'),
            if (order.couponDiscount > 0)
              line('Coupon${order.couponCode != null ? ' ${order.couponCode}' : ''}',
                  '-${_money(order.couponDiscount, currency)}'),
            if (order.manualDiscount > 0)
              line('Discount', '-${_money(order.manualDiscount, currency)}'),
            if (order.tax > 0)
              line(
                  '${business.taxLabel}'
                  '${order.taxPercent > 0 ? ' ${order.taxPercent.toStringAsFixed(0)}%' : ''}',
                  _money(order.tax, currency)),

            divider(),

            line('TOTAL', _money(order.totalAmount, currency), bold: true),

            ...order.payments.map(
              (p) => line(p.method, _money(p.amount, currency)),
            ),

            if (order.outstandingAmount > 0)
              line('BALANCE DUE', _money(order.outstandingAmount, currency),
                  bold: true),

            pw.SizedBox(height: 8),

            if ((order.barcodeData ?? '').isNotEmpty)
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.code128(),
                  data: order.barcodeData!,
                  width: 150,
                  height: 34,
                  drawText: true,
                  textStyle: const pw.TextStyle(fontSize: 6),
                ),
              ),

            pw.SizedBox(height: 6),
            pw.Center(
              child: pw.Text(
                business.receiptFooter ?? 'Shukriya! Dobara tashreef laayen.',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 7),
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ACTIONS
  // ══════════════════════════════════════════════════════════════════════════

  /// Print dialog kholta hai — Bluetooth/USB thermal printer aur normal
  /// printers dono isi se chalte hain.
  Future<void> printA4({
    required OrderEntity order,
    required BusinessEntity business,
  }) async {
    await Printing.layoutPdf(
      name: 'Invoice-${order.orderNumber}',
      format: PdfPageFormat.a4,
      onLayout: (_) => buildA4Invoice(order: order, business: business),
    );
  }

  Future<void> printThermal({
    required OrderEntity order,
    required BusinessEntity business,
  }) async {
    await Printing.layoutPdf(
      name: 'Receipt-${order.orderNumber}',
      format: const PdfPageFormat(80 * PdfPageFormat.mm, double.infinity),
      onLayout: (_) => buildThermalReceipt(order: order, business: business),
    );
  }

  /// PDF ko temp file mein likh kar share sheet kholta hai.
  /// Wahan se WhatsApp, Email, Drive — sab options milte hain.
  Future<void> shareInvoice({
    required OrderEntity order,
    required BusinessEntity business,
    bool thermal = false,
    String? message,
  }) async {
    final bytes = thermal
        ? await buildThermalReceipt(order: order, business: business)
        : await buildA4Invoice(order: order, business: business);

    final file = await _writeTempPdf(
      bytes,
      thermal ? 'Receipt-${order.orderNumber}' : 'Invoice-${order.orderNumber}',
    );

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      text: message ?? defaultInvoiceMessage(order, business),
      subject: 'Invoice ${order.orderNumber} — ${business.name}',
    );
  }

  Future<File> _writeTempPdf(Uint8List bytes, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Invoice ke saath jane wala default message.
  String defaultInvoiceMessage(OrderEntity order, BusinessEntity business) {
    final currency = business.currency == 'PKR' ? 'Rs.' : business.currency;
    final buffer = StringBuffer()
      ..writeln('Assalam-o-Alaikum ${order.customerName ?? ''},')
      ..writeln()
      ..writeln('Aap ke order ${order.orderNumber} ka invoice attached hai.')
      ..writeln('Total: ${_money(order.totalAmount, currency)}');

    if (order.outstandingAmount > 0) {
      buffer.writeln('Balance due: ${_money(order.outstandingAmount, currency)}');
    }
    if (order.deliveryDate != null) {
      buffer.writeln('Delivery: ${_dateOnlyFmt.format(order.deliveryDate!)}');
    }

    buffer
      ..writeln()
      ..write(business.name);

    return buffer.toString();
  }
}

const invoiceService = InvoiceService();
