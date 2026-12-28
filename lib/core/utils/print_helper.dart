import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../features/book_diary/domain/entities/book_entity.dart';

class PrintHelper {
  static Future<void> printBookEntry(
    BookEntity book,
    String childName, {
    String isRequiredLabel = 'Povinné čítanie',
    String isOptionalLabel = 'Nepovinné čítanie',
    String printedByLabel = 'Čitateľ: ',
    String dateLabel = 'Dátum: ',
  }) async {
    final doc = pw.Document();
    
    // Load Roboto font from Google Fonts dynamically to support Slovak diacritics
    final fontNormal = await PdfGoogleFonts.robotoRegular();
    final fontBold = await PdfGoogleFonts.robotoBold();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Center(
                  child: pw.Text(
                    "ČITATEĽSKÝ DENNÍK",
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 24,
                      color: PdfColors.indigo900,
                    ),
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Center(
                  child: pw.Container(
                    height: 2,
                    width: 120,
                    color: PdfColors.indigo900,
                  ),
                ),
                pw.SizedBox(height: 24),

                // Info Container
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                    border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            "$printedByLabel$childName",
                            style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.grey800),
                          ),
                          pw.Text(
                            "$dateLabel${book.createdAt.day}.${book.createdAt.month}.${book.createdAt.year}",
                            style: pw.TextStyle(font: fontNormal, fontSize: 10, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      pw.Container(height: 0.5, color: PdfColors.grey400),
                      pw.SizedBox(height: 10),
                      pw.RichText(
                        text: pw.TextSpan(
                          style: pw.TextStyle(font: fontNormal, fontSize: 13, color: PdfColors.black),
                          children: [
                            pw.TextSpan(text: "Kniha:  ", style: pw.TextStyle(font: fontBold, color: PdfColors.indigo800)),
                            pw.TextSpan(text: book.title),
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.RichText(
                        text: pw.TextSpan(
                          style: pw.TextStyle(font: fontNormal, fontSize: 13, color: PdfColors.black),
                          children: [
                            pw.TextSpan(text: "Autor:  ", style: pw.TextStyle(font: fontBold, color: PdfColors.indigo800)),
                            pw.TextSpan(text: book.author),
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: book.isRequired ? PdfColors.red50 : PdfColors.green50,
                          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                          border: pw.Border.all(
                            color: book.isRequired ? PdfColors.red200 : PdfColors.green200,
                            width: 0.5,
                          ),
                        ),
                        child: pw.Text(
                          book.isRequired ? isRequiredLabel : isOptionalLabel,
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 9,
                            color: book.isRequired ? PdfColors.red900 : PdfColors.green900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 24),

                // Notes Title
                pw.Text(
                  "Poznámky a obsah čitateľa:",
                  style: pw.TextStyle(font: fontBold, fontSize: 14, color: PdfColors.indigo900),
                ),
                pw.SizedBox(height: 8),

                // Notes Box
                pw.Expanded(
                  child: pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(16),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Text(
                      book.notes,
                      style: pw.TextStyle(
                        font: fontNormal,
                        fontSize: 11,
                        height: 1.5,
                        color: PdfColors.grey900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    // Launch native print dialog
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: "${book.title}_obsah",
    );
  }
}
