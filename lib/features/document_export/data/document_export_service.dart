import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../templates/domain/template_document.dart';

class DocumentExportException implements Exception {
  const DocumentExportException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DocumentExportService {
  Future<Uint8List> exportPdf(TemplateDocument document) async {
    final fontData = await rootBundle.load('assets/fonts/NotoSans.ttf');
    final font = pw.Font.ttf(fontData);
    final pdf = pw.Document(theme: pw.ThemeData.withFont(base: font));
    final page = document.page;
    final format = page.size == 'Letter'
        ? PdfPageFormat.letter
        : PdfPageFormat.a4;
    final marginTop = page.marginTopMm * PdfPageFormat.mm;
    final marginRight = page.marginRightMm * PdfPageFormat.mm;
    final marginBottom = page.marginBottomMm * PdfPageFormat.mm;
    final marginLeft = page.marginLeftMm * PdfPageFormat.mm;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: pw.EdgeInsets.fromLTRB(
          marginLeft,
          marginTop,
          marginRight,
          marginBottom,
        ),
        header: (context) => pw.SizedBox(),
        footer: page.showPageNumbers
            ? (context) => pw.Container(
                alignment: pw.Alignment.center,
                margin: const pw.EdgeInsets.only(top: 12),
                child: pw.Text(
                  'Sayfa ${context.pageNumber} / ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              )
            : null,
        build: (context) => _pdfBlocks(document),
      ),
    );
    return pdf.save();
  }

  List<pw.Widget> _pdfBlocks(TemplateDocument document) {
    final output = <pw.Widget>[];
    for (final block in document.blocks) {
      final style = pw.TextStyle(
        fontSize: block.style.fontSizePt ?? document.page.fontSizePt,
        fontWeight: block.style.bold
            ? pw.FontWeight.bold
            : pw.FontWeight.normal,
        fontStyle: block.style.italic
            ? pw.FontStyle.italic
            : pw.FontStyle.normal,
        decoration: block.style.underline
            ? pw.TextDecoration.underline
            : pw.TextDecoration.none,
      );
      final alignment = switch (block.style.align) {
        BlockAlignment.center => pw.TextAlign.center,
        BlockAlignment.right => pw.TextAlign.right,
        BlockAlignment.justify => pw.TextAlign.justify,
        BlockAlignment.left => pw.TextAlign.left,
      };
      switch (block.type) {
        case TemplateBlockType.heading:
        case TemplateBlockType.paragraph:
        case TemplateBlockType.field:
          if (block.text.trim().isNotEmpty) {
            output.add(
              pw.Padding(
                padding: pw.EdgeInsets.only(
                  top: block.style.spaceBeforeMm * PdfPageFormat.mm,
                  bottom: block.style.spaceAfterMm * PdfPageFormat.mm,
                ),
                child: pw.Text(
                  block.type == TemplateBlockType.field
                      ? (block.fieldKey.isEmpty
                            ? block.text
                            : '{{${block.fieldKey}}}')
                      : block.text,
                  style: style,
                  textAlign: alignment,
                ),
              ),
            );
          }
        case TemplateBlockType.table:
          if (block.tableRows.isNotEmpty) {
            final columnCount = block.tableRows.fold<int>(
              1,
              (value, row) => row.length > value ? row.length : value,
            );
            output.add(
              pw.Padding(
                padding: pw.EdgeInsets.only(
                  bottom: block.style.spaceAfterMm * PdfPageFormat.mm,
                ),
                child: pw.Table(
                  border: block.tableBorder
                      ? pw.TableBorder.all(width: 0.5)
                      : pw.TableBorder(),
                  children: <pw.TableRow>[
                    for (int r = 0; r < block.tableRows.length; r++)
                      pw.TableRow(
                        decoration: r == 0 && block.tableHeader
                            ? const pw.BoxDecoration(
                                color: PdfColor(0.97, 0.98, 0.99),
                              )
                            : null,
                        children: <pw.Widget>[
                          for (int c = 0; c < columnCount; c++)
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(4),
                              child: pw.Text(
                                c < block.tableRows[r].length
                                    ? block.tableRows[r][c]
                                    : '',
                                style: r == 0 && block.tableHeader
                                    ? style.copyWith(
                                        fontWeight: pw.FontWeight.bold,
                                      )
                                    : style,
                                textAlign: alignment,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }
        case TemplateBlockType.list:
          for (int i = 0; i < block.items.length; i++) {
            output.add(
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.SizedBox(
                    width: 18,
                    child: pw.Text(
                      block.ordered ? '${i + 1}.' : '•',
                      style: style,
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      block.items[i],
                      style: style,
                      textAlign: alignment,
                    ),
                  ),
                ],
              ),
            );
          }
        case TemplateBlockType.decisions:
          for (int i = 0; i < block.items.length; i++) {
            final prefix = block.autoNumbering
                ? '${block.numberingPrefix.trim()} ${i + 1}: '
                : '';
            output.add(pw.Text('$prefix${block.items[i]}', style: style));
          }
        case TemplateBlockType.pageBreak:
          output.add(pw.NewPage());
        case TemplateBlockType.spacer:
          output.add(pw.SizedBox(height: block.heightMm * PdfPageFormat.mm));
        case TemplateBlockType.divider:
          output.add(
            pw.Container(
              height: block.thickness * PdfPageFormat.mm,
              color: PdfColors.grey300,
            ),
          );
        case TemplateBlockType.repeatable:
        case TemplateBlockType.conditional:
        case TemplateBlockType.unknown:
          break;
      }
    }
    return output;
  }

  Future<Uint8List> exportDocx(TemplateDocument document) async {
    final archive = Archive();
    final page = document.page;
    final marginTop = (page.marginTopMm * 56.6929).round();
    final marginRight = (page.marginRightMm * 56.6929).round();
    final marginBottom = (page.marginBottomMm * 56.6929).round();
    final marginLeft = (page.marginLeftMm * 56.6929).round();

    final body = <String>[];
    for (final block in document.blocks) {
      body.addAll(_docxBlock(block));
    }
    if (page.showPageNumbers) {
      body.add(
        '<w:p><w:pPr><w:jc w:val="center"/></w:pPr>'
        '<w:r><w:fldChar w:fldCharType="begin"/></w:r>'
        '<w:r><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>'
        '<w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>',
      );
    }

    final documentXml =
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:body>${body.join()}
<w:sectPr>
<w:pgSz w:w="${page.landscape ? 16838 : 11906}" w:h="${page.landscape ? 11906 : 16838}" w:orient="${page.landscape ? 'landscape' : 'portrait'}"/>
<w:pgMar w:top="$marginTop" w:right="$marginRight" w:bottom="$marginBottom" w:left="$marginLeft" w:header="720" w:footer="720" w:gutter="0"/>
</w:sectPr>
</w:body></w:document>''';

    archive.addFile(
      ArchiveFile(
        '[Content_Types].xml',
        _contentTypesXml.length,
        Uint8List.fromList(_contentTypesXml.codeUnits),
      ),
    );
    archive.addFile(
      ArchiveFile(
        '_rels/.rels',
        _rootRelsXml.length,
        Uint8List.fromList(_rootRelsXml.codeUnits),
      ),
    );
    archive.addFile(
      ArchiveFile(
        'word/document.xml',
        documentXml.length,
        Uint8List.fromList(documentXml.codeUnits),
      ),
    );
    archive.addFile(
      ArchiveFile(
        'word/styles.xml',
        _stylesXml.length,
        Uint8List.fromList(_stylesXml.codeUnits),
      ),
    );
    archive.addFile(
      ArchiveFile(
        'word/_rels/document.xml.rels',
        _documentRelsXml.length,
        Uint8List.fromList(_documentRelsXml.codeUnits),
      ),
    );

    final bytes = ZipEncoder().encode(archive);
    if (bytes == null) {
      throw const DocumentExportException('DOCX dosyası oluşturulamadı.');
    }
    return Uint8List.fromList(bytes);
  }

  List<String> _docxBlock(TemplateBlock block) {
    switch (block.type) {
      case TemplateBlockType.heading:
      case TemplateBlockType.paragraph:
      case TemplateBlockType.field:
        final text = block.type == TemplateBlockType.field
            ? (block.fieldKey.isEmpty ? block.text : '{{${block.fieldKey}}}')
            : block.text;
        final align = switch (block.style.align) {
          BlockAlignment.center => 'center',
          BlockAlignment.right => 'right',
          BlockAlignment.justify => 'both',
          BlockAlignment.left => 'left',
        };
        final bold = block.style.bold
            ? '<w:b/>'
            : block.type == TemplateBlockType.heading
            ? '<w:b/>'
            : '';
        final italic = block.style.italic ? '<w:i/>' : '';
        final underline = block.style.underline ? '<w:u w:val="single"/>' : '';
        final size = ((block.style.fontSizePt ?? 11) * 2).round();
        return <String>[
          '<w:p><w:pPr><w:jc w:val="$align"/></w:pPr>'
              '<w:r><w:rPr>$bold$italic$underline'
              '<w:sz w:val="$size"/></w:rPr>'
              '<w:t xml:space="preserve">${_xmlEscape(text)}</w:t>'
              '</w:r></w:p>',
        ];
      case TemplateBlockType.table:
        final rows = <String>[];
        for (final row in block.tableRows) {
          final cells = row
              .map(
                (cell) =>
                    '<w:tc><w:p><w:r><w:t xml:space="preserve">${_xmlEscape(cell)}</w:t></w:r></w:p></w:tc>',
              )
              .join();
          rows.add('<w:tr>$cells</w:tr>');
        }
        final borders = block.tableBorder
            ? '<w:tblBorders><w:top w:val="single" w:sz="4"/><w:left w:val="single" w:sz="4"/><w:bottom w:val="single" w:sz="4"/><w:right w:val="single" w:sz="4"/><w:insideH w:val="single" w:sz="4"/><w:insideV w:val="single" w:sz="4"/></w:tblBorders>'
            : '';
        return <String>[
          '<w:tbl><w:tblPr>$borders</w:tblPr><w:tblBody>${rows.join()}</w:tblBody></w:tbl>',
        ];
      case TemplateBlockType.list:
        return block.items
            .map(
              (item) =>
                  '<w:p><w:pPr><w:numPr><w:ilvl w:val="0"/><w:numId w:val="${block.ordered ? 1 : 2}"/></w:numPr></w:pPr><w:r><w:t xml:space="preserve">${_xmlEscape(item)}</w:t></w:r></w:p>',
            )
            .toList();
      case TemplateBlockType.decisions:
        return block.items.asMap().entries.map((entry) {
          final prefix = block.autoNumbering
              ? '${block.numberingPrefix.trim()} ${entry.key + 1}: '
              : '';
          return '<w:p><w:r><w:t xml:space="preserve">$prefix${_xmlEscape(entry.value)}</w:t></w:r></w:p>';
        }).toList();
      case TemplateBlockType.pageBreak:
        return const <String>['<w:p><w:r><w:br w:type="page"/></w:r></w:p>'];
      case TemplateBlockType.spacer:
        return <String>[
          '<w:p><w:pPr><w:spacing w:after="${(block.heightMm * 56.6929).round()}"/></w:pPr></w:p>',
        ];
      case TemplateBlockType.divider:
        return const <String>[
          '<w:p><w:pPr><w:pBdr><w:bottom w:val="single" w:sz="4" w:color="D1D5DB"/></w:pBdr></w:pPr></w:p>',
        ];
      case TemplateBlockType.repeatable:
      case TemplateBlockType.conditional:
      case TemplateBlockType.unknown:
        return const <String>[];
    }
  }

  String _xmlEscape(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static const _contentTypesXml =
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''';

  static const _rootRelsXml =
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';

  static const _documentRelsXml =
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';

  static const _stylesXml =
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/><w:sz w:val="22"/></w:rPr></w:rPrDefault></w:docDefaults>
</w:styles>''';
}
