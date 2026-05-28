import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/cubiplan_models.dart';

class PdfExportService {
  static Future<void> shareQuotation(CubiProject project) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'CubiPlan Quotation',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text('Project: ${project.projectName}'),
          pw.Text(
            'Customer: ${project.customerName.isEmpty ? '-' : project.customerName}',
          ),
          pw.Text('Phone: ${phoneOrDash(project.phoneNumber)}'),
          pw.Text('Site: ${project.siteAddress}'),
          if (project.locationUrl.isNotEmpty)
            pw.Text('Location: ${project.locationUrl}'),
          if (project.notes.isNotEmpty) pw.Text('Notes: ${project.notes}'),
          pw.SizedBox(height: 20),
          pw.Text(
            'Area Calculation Details',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          for (final room in project.rooms) ...[
            pw.Text(
              room.name,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.TableHelper.fromTextArray(
              headers: ['Item', 'Calculation', 'Area'],
              data: [
                for (final item in room.divisions)
                  [item.kind, _calculationText(item), sqft(item.area)],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFE6EFEC),
              ),
              cellAlignment: pw.Alignment.centerLeft,
            ),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text('${room.name} Total: ${sqft(room.area)}'),
            ),
            pw.SizedBox(height: 14),
          ],
          pw.SizedBox(height: 18),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Total Area: ${sqft(project.totalArea)}'),
                pw.Text('Rate per sq.ft: ${money(project.pricePerSqft)}'),
                pw.SizedBox(height: 8),
                pw.Text(
                  '${cleanNumber(project.totalArea)} x ${cleanNumber(project.pricePerSqft)} = ${money(project.finalAmount)}',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    await Printing.sharePdf(
      bytes: await document.save(),
      filename: '${project.projectName.replaceAll(' ', '_')}_quotation.pdf',
    );
  }
}

String _calculationText(CubiDivision item) {
  final quantity = item.quantity == 1 ? '' : ' (${cleanNumber(item.quantity)})';
  final base =
      '${cleanNumber(item.widthFeet)} x ${cleanNumber(item.heightFeet)}$quantity';
  if (!item.hasInnerPlates || item.innerPlateArea == 0) return base;
  return '$base + Plate ${cleanNumber(item.plateWidthFeet)} x ${cleanNumber(item.plateHeightFeet)} (${cleanNumber(item.plateQuantity)})';
}
