import 'package:flutter/services.dart' show Uint8List, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/l10n/tr.dart';
import '../../core/theme/look.dart';
import '../user/screens/detection_analysis_result.dart';
import 'scan_report.dart';

/// The pieces shared by the PDF of one scan and the PDF of a month.

const _green = PdfColor.fromInt(0xFF17733D);
const _pale = PdfColor.fromInt(0xFFEAF5EC);
const _muted = PdfColor.fromInt(0xFF56665B);
const _line = PdfColor.fromInt(0xFFE1E9E2);
const _warnInk = PdfColor.fromInt(0xFF6E3500);
const _warnBack = PdfColor.fromInt(0xFFFFF4E5);

Future<pw.Document> newReportDocument() async {
  Future<pw.Font> font(String weight) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/Figtree-$weight.ttf'));
  return pw.Document(
      theme: pw.ThemeData.withFont(
          base: await font('Regular'), bold: await font('Bold')));
}

pw.MultiPage reportPages(List<pw.Widget> Function() build) => pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 10),
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _line))),
        child: pw.Row(children: [
          pw.Expanded(
              child: pw.Text('PadizDoctor. ${ScanReport.warning}',
                  style: const pw.TextStyle(fontSize: 8, color: _muted))),
          pw.SizedBox(width: 12),
          pw.Text('${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: _muted)),
        ]),
      ),
      build: (_) => build(),
    );

pw.Widget pdfBanner(String title, [String? subtitle]) => pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: const pw.BoxDecoration(
          color: _green,
          borderRadius: pw.BorderRadius.all(pw.Radius.circular(10))),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('PadizDoctor',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.white)),
          pw.Text(title,
              style: pw.TextStyle(
                  fontSize: 22,
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold)),
          if (subtitle != null)
            pw.Text(subtitle,
                style:
                    const pw.TextStyle(fontSize: 11, color: PdfColors.white)),
        ],
      ),
    );

pw.Widget pdfHeading(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
      child: pw.Text(text,
          style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
    );

pw.Widget pdfTable(List<String> headers, List<List<String>> rows) =>
    pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: _line),
          bottom: pw.BorderSide(color: _line)),
      headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      cellStyle: const pw.TextStyle(fontSize: 10),
      headerDecoration: const pw.BoxDecoration(color: _pale),
      headerAlignment: pw.Alignment.centerLeft,
      cellAlignment: pw.Alignment.centerLeft,
    );

pw.Widget _facts(ScanReport report) => pw.Column(children: [
      for (final (label, value) in report.facts)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                  width: 90,
                  child: pw.Text(label,
                      style: const pw.TextStyle(fontSize: 11, color: _muted))),
              pw.Expanded(
                  child: value == report.coordinates
                      ? pw.UrlLink(
                          destination: report.mapLink!,
                          child: pw.Text('$value (${tr('open map')})',
                              style: const pw.TextStyle(
                                  fontSize: 11,
                                  color: _green,
                                  decoration: pw.TextDecoration.underline)))
                      : pw.Text(value,
                          style: const pw.TextStyle(fontSize: 11))),
            ],
          ),
        ),
    ]);

pw.Widget _diseaseTitle(FoundDisease disease) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12, bottom: 4),
      child: pw.Row(children: [
        pw.Container(
          width: 11,
          height: 11,
          margin: const pw.EdgeInsets.only(right: 7),
          decoration: pw.BoxDecoration(
              border: pw.Border.all(
                  color: PdfColor.fromInt(markColor(disease.id).toARGB32()),
                  width: 3)),
        ),
        pw.Text(disease.name,
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(width: 10),
        pw.Text(ScanReport.matchLine(disease),
            style: const pw.TextStyle(fontSize: 10, color: _muted)),
      ]),
    );

pw.Widget _part(String title, String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title,
              style:
                  pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.Text(text, style: const pw.TextStyle(fontSize: 11)),
        ],
      ),
    );

/// What [disease] looks like and what to do about it, under its name.
List<pw.Widget> pdfAdviceFor(FoundDisease disease) =>
    _headed(pdfHeading(disease.name), pdfAdvice(disease));

/// What the disease looks like and what to do about it.
List<pw.Widget> pdfAdvice(FoundDisease disease) => [
      if (disease.symptoms.isNotEmpty) _part(tr('Symptoms'), disease.symptoms),
      if (disease.organic.isNotEmpty)
        _part(tr('Organic method'), disease.organic),
      if (disease.chemical.isNotEmpty)
        _part(tr('Chemical method'), disease.chemical),
    ];

/// One scan: its details, photo and result, with advice when [advice] is true.
List<pw.Widget> pdfScan(ScanReport report, Uint8List? photo,
        {bool advice = true, double photoHeight = 300}) =>
    [
      _facts(report),
      pw.SizedBox(height: 12),
      if (photo != null)
        pw.Center(
            child: pw.Image(pw.MemoryImage(photo),
                height: photoHeight, fit: pw.BoxFit.contain))
      else
        pw.Container(
          height: 60,
          width: double.infinity,
          color: _pale,
          child: pw.Center(child: pw.Text(tr('Photo not available'))),
        ),
      if (report.diseases.isEmpty) ...[
        pdfHeading(report.result),
        pw.Text(ScanReport.noneFound, style: const pw.TextStyle(fontSize: 11)),
      ],
      for (final disease in report.diseases)
        if (advice)
          ..._headed(_diseaseTitle(disease), pdfAdvice(disease))
        else
          _diseaseTitle(disease),
    ];

/// [heading] kept on the same page as the first of [parts].
List<pw.Widget> _headed(pw.Widget heading, List<pw.Widget> parts) => [
      pw.Inseparable(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [heading, if (parts.isNotEmpty) parts.first],
        ),
      ),
      ...parts.skip(1),
    ];

pw.Widget pdfWarning() => pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.all(10),
      decoration: const pw.BoxDecoration(
          color: _warnBack,
          borderRadius: pw.BorderRadius.all(pw.Radius.circular(8))),
      child: pw.Text(ScanReport.warning,
          style: const pw.TextStyle(fontSize: 11, color: _warnInk)),
    );

/// The PDF of one scan.
Future<Uint8List> buildScanPdf(ScanReport report, Uint8List? photo) async {
  final pdf = await newReportDocument();
  pdf.addPage(reportPages(() => [
        pdfBanner(tr('Padi leaf report')),
        pw.SizedBox(height: 14),
        ...pdfScan(report, photo),
        pdfWarning(),
      ]));
  return pdf.save();
}
