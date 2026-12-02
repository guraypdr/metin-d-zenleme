import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/template_document.dart';

/// `#RRGGBB` veya `#AARRGGBB` metnini renge çevirir.
Color parseHexColor(String value, {Color fallback = AppColors.textPrimary}) {
  final String cleaned = value.replaceAll('#', '').trim();
  if (cleaned.isEmpty) return fallback;
  final String normalized = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
  final int? parsed = int.tryParse(normalized, radix: 16);
  return parsed == null ? fallback : Color(parsed);
}

TextAlign textAlignFor(BlockAlignment alignment) {
  return switch (alignment) {
    BlockAlignment.left => TextAlign.left,
    BlockAlignment.center => TextAlign.center,
    BlockAlignment.right => TextAlign.right,
    BlockAlignment.justify => TextAlign.justify,
  };
}

/// Ölçekli mm ve punto dönüşümleri.
class TemplatePageMetrics {
  const TemplatePageMetrics({required this.page, required this.scale});

  final TemplatePageSettings page;
  final double scale;

  double px(double mm) => mm * 96 / 25.4 * scale;

  double font(double pt) => pt * 96 / 72 * scale;
}

/// Tek bir bloğu A4 sayfa görünümünde çizer. Hem düzenleyici tuvali hem
/// önizleme aynı bileşeni kullanır.
class TemplateBlockRenderer extends StatelessWidget {
  const TemplateBlockRenderer({
    super.key,
    required this.block,
    required this.page,
    required this.scale,
    this.preview = false,
    this.fieldLabels = const <String, String>{},
  });

  final TemplateBlock block;
  final TemplatePageSettings page;
  final double scale;
  final bool preview;
  final Map<String, String> fieldLabels;

  @override
  Widget build(BuildContext context) {
    final TemplatePageMetrics metrics = TemplatePageMetrics(
      page: page,
      scale: scale,
    );
    final BlockStyle style = block.style;
    final double fontSize = style.fontSizePt ?? page.fontSizePt;
    final TextStyle textStyle = TextStyle(
      fontFamily: page.fontFamily,
      fontSize: metrics.font(fontSize),
      height: style.lineHeight ?? page.lineHeight,
      fontWeight: style.bold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: style.italic ? FontStyle.italic : FontStyle.normal,
      decoration: style.underline
          ? TextDecoration.underline
          : TextDecoration.none,
      decorationColor: parseHexColor(style.color),
      color: parseHexColor(style.color),
    );
    final TextAlign align = textAlignFor(style.align);

    final Widget content = switch (block.type) {
      TemplateBlockType.heading => _TextContent(
        block: block,
        textStyle: textStyle.copyWith(
          fontSize: metrics.font(fontSize),
          fontWeight: FontWeight.w700,
        ),
        align: align,
        preview: preview,
        fieldLabels: fieldLabels,
        placeholder: 'Başlık metni',
      ),
      TemplateBlockType.paragraph => _TextContent(
        block: block,
        textStyle: textStyle,
        align: align,
        preview: preview,
        fieldLabels: fieldLabels,
        placeholder: 'Paragraf metni',
      ),
      TemplateBlockType.field => _FieldContent(
        block: block,
        textStyle: textStyle,
        align: align,
        preview: preview,
        fieldLabels: fieldLabels,
      ),
      TemplateBlockType.table => _TableContent(
        block: block,
        metrics: metrics,
        textStyle: textStyle,
        align: align,
        preview: preview,
        fieldLabels: fieldLabels,
      ),
      TemplateBlockType.list => _ListContent(
        block: block,
        metrics: metrics,
        textStyle: textStyle,
        align: align,
        preview: preview,
      ),
      TemplateBlockType.decisions => _DecisionsContent(
        block: block,
        metrics: metrics,
        textStyle: textStyle,
        align: align,
        preview: preview,
      ),
      TemplateBlockType.pageBreak => _PageBreakContent(
        metrics: metrics,
        preview: preview,
      ),
      TemplateBlockType.spacer => SizedBox(height: metrics.px(block.heightMm)),
      TemplateBlockType.divider => Container(
        height: metrics.px(block.thickness).clamp(0.5, 8),
        color: parseHexColor(block.color, fallback: AppColors.borderStrong),
      ),
      TemplateBlockType.repeatable ||
      TemplateBlockType.conditional ||
      TemplateBlockType.unknown => _UnsupportedContent(
        metrics: metrics,
        type: block.type,
      ),
    };

    return Padding(
      padding: EdgeInsets.only(
        top: metrics.px(style.spaceBeforeMm),
        bottom: metrics.px(style.spaceAfterMm),
      ),
      child: content,
    );
  }
}

class _TextContent extends StatelessWidget {
  const _TextContent({
    required this.block,
    required this.textStyle,
    required this.align,
    required this.preview,
    required this.fieldLabels,
    required this.placeholder,
  });

  final TemplateBlock block;
  final TextStyle textStyle;
  final TextAlign align;
  final bool preview;
  final String placeholder;
  final Map<String, String> fieldLabels;

  @override
  Widget build(BuildContext context) {
    final bool isEmpty = block.text.trim().isEmpty;
    if (isEmpty && preview) return const SizedBox.shrink();
    if (isEmpty) {
      return Text(
        placeholder,
        textAlign: align,
        style: textStyle.copyWith(
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    return _InlineTokenText(
      text: block.text,
      align: align,
      textStyle: textStyle,
      preview: preview,
      fieldLabels: fieldLabels,
    );
  }
}

class _InlineTokenText extends StatelessWidget {
  const _InlineTokenText({
    required this.text,
    required this.align,
    required this.textStyle,
    this.preview = false,
    this.fieldLabels = const <String, String>{},
  });

  final String text;
  final TextAlign align;
  final TextStyle textStyle;
  final bool preview;
  final Map<String, String> fieldLabels;

  @override
  Widget build(BuildContext context) {
    if (preview) {
      final previewText = text.replaceAllMapped(
        RegExp(r'\{\{([^}]+)\}\}'),
        (match) => '[${fieldLabels[match.group(1)!] ?? match.group(1)!}]',
      );
      return Text(previewText, textAlign: align, style: textStyle);
    }
    final matches = RegExp(
      r'\{\{([^}]+)\}\}',
    ).allMatches(text).toList(growable: false);
    if (matches.isEmpty) {
      return Text(text, textAlign: align, style: textStyle);
    }

    final spans = <InlineSpan>[];
    int cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, match.start), style: textStyle),
        );
      }
      final key = match.group(1)!.trim();
      final label = fieldLabels[key] ?? key;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              label,
              style: textStyle.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: textStyle));
    }
    return Text.rich(TextSpan(children: spans), textAlign: align);
  }
}

class _FieldContent extends StatelessWidget {
  const _FieldContent({
    required this.block,
    required this.textStyle,
    required this.align,
    required this.preview,
    required this.fieldLabels,
  });

  final TemplateBlock block;
  final TextStyle textStyle;
  final TextAlign align;
  final bool preview;
  final Map<String, String> fieldLabels;

  @override
  Widget build(BuildContext context) {
    final String key = block.fieldKey.trim();
    if (key.isEmpty) {
      return Text(block.text, textAlign: align, style: textStyle);
    }
    return Text(
      preview ? '[${fieldLabels[key] ?? key}]' : '{{$key}}',
      textAlign: align,
      style: textStyle,
    );
  }
}

class _TableContent extends StatelessWidget {
  const _TableContent({
    required this.block,
    required this.metrics,
    required this.textStyle,
    required this.align,
    required this.preview,
    required this.fieldLabels,
  });

  final TemplateBlock block;
  final TemplatePageMetrics metrics;
  final TextStyle textStyle;
  final TextAlign align;
  final bool preview;
  final Map<String, String> fieldLabels;

  @override
  Widget build(BuildContext context) {
    final List<List<String>> rows = block.tableRows;
    if (rows.isEmpty) {
      return Text(
        preview ? '' : 'Tablo boş — özellik panelinden satır ekleyin.',
        style: textStyle.copyWith(
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    final int columnCount = rows.fold<int>(
      1,
      (int value, List<String> row) => row.length > value ? row.length : value,
    );
    const Color borderColor = AppColors.borderStrong;
    final TextStyle cellStyle = textStyle.copyWith(
      fontSize: textStyle.fontSize,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Table(
        defaultColumnWidth: const FlexColumnWidth(),
        border: block.tableBorder
            ? TableBorder.all(color: borderColor, width: 0.6)
            : null,
        children: <TableRow>[
          for (int r = 0; r < rows.length; r++)
            TableRow(
              decoration: r == 0 && block.tableHeader
                  ? const BoxDecoration(color: Color(0xFFF7F8FC))
                  : null,
              children: <Widget>[
                for (int c = 0; c < columnCount; c++)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: metrics.px(1.6),
                      vertical: metrics.px(1.2),
                    ),
                    child: _InlineTokenText(
                      text: c < rows[r].length ? rows[r][c] : '',
                      align: align,
                      textStyle: r == 0 && block.tableHeader
                          ? cellStyle.copyWith(fontWeight: FontWeight.w600)
                          : cellStyle,
                      preview: preview,
                      fieldLabels: fieldLabels,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ListContent extends StatelessWidget {
  const _ListContent({
    required this.block,
    required this.metrics,
    required this.textStyle,
    required this.align,
    required this.preview,
  });

  final TemplateBlock block;
  final TemplatePageMetrics metrics;
  final TextStyle textStyle;
  final TextAlign align;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    if (block.items.isEmpty) {
      return Text(
        preview ? '' : 'Liste boş — özellik panelinden madde ekleyin.',
        style: textStyle.copyWith(
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < block.items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: metrics.px(1)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: metrics.px(5),
                  child: Text(
                    block.ordered ? '${i + 1}.' : '•',
                    style: textStyle,
                  ),
                ),
                Expanded(
                  child: Text(
                    block.items[i],
                    textAlign: align,
                    style: textStyle,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DecisionsContent extends StatelessWidget {
  const _DecisionsContent({
    required this.block,
    required this.metrics,
    required this.textStyle,
    required this.align,
    required this.preview,
  });

  final TemplateBlock block;
  final TemplatePageMetrics metrics;
  final TextStyle textStyle;
  final TextAlign align;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    if (block.items.isEmpty) {
      return Text(
        preview ? '' : 'Karar metni yok — özellik panelinden ekleyin.',
        style: textStyle.copyWith(
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    final String prefix = block.numberingPrefix.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < block.items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: metrics.px(1.2)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (block.autoNumbering && prefix.isNotEmpty) ...<Widget>[
                  Text('$prefix ${i + 1}: ', style: textStyle),
                ],
                Expanded(
                  child: Text(
                    block.items[i],
                    textAlign: align,
                    style: textStyle,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PageBreakContent extends StatelessWidget {
  const _PageBreakContent({required this.metrics, required this.preview});

  final TemplatePageMetrics metrics;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    if (preview) return SizedBox(height: metrics.px(5));
    return Padding(
      padding: EdgeInsets.symmetric(vertical: metrics.px(1)),
      child: Row(
        children: <Widget>[
          const Expanded(child: Divider(color: AppColors.borderStrong)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              'SAYFA SONU',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.borderStrong)),
        ],
      ),
    );
  }
}

class _UnsupportedContent extends StatelessWidget {
  const _UnsupportedContent({required this.metrics, required this.type});

  final TemplatePageMetrics metrics;
  final TemplateBlockType type;

  @override
  Widget build(BuildContext context) {
    final String label = switch (type) {
      TemplateBlockType.repeatable => 'Tekrarlı bölüm (Aşama 4)',
      TemplateBlockType.conditional => 'Koşullu içerik (Aşama 4)',
      _ => 'Desteklenmeyen blok',
    };
    return Container(
      padding: EdgeInsets.all(metrics.px(2)),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFFFEDF89)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: metrics.font(9),
          color: AppColors.warning,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Önizleme ve dışa aktarma için sabit A4 sayfa görünümü.
class TemplatePageView extends StatelessWidget {
  const TemplatePageView({
    super.key,
    required this.page,
    required this.blocks,
    required this.scale,
    this.showFooter = true,
    this.fieldLabels = const <String, String>{},
  });

  final TemplatePageSettings page;
  final List<TemplateBlock> blocks;
  final double scale;
  final bool showFooter;
  final Map<String, String> fieldLabels;

  @override
  Widget build(BuildContext context) {
    final TemplatePageMetrics metrics = TemplatePageMetrics(
      page: page,
      scale: scale,
    );
    final double width = page.widthPx * scale;
    final double minHeight = page.heightPx * scale;

    return Container(
      width: width,
      constraints: BoxConstraints(minHeight: minHeight),
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
        metrics.px(page.marginLeftMm),
        metrics.px(page.marginTopMm),
        metrics.px(page.marginRightMm),
        metrics.px(page.marginBottomMm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (blocks.isEmpty)
            Text(
              'Bu şablon henüz boş.',
              style: TextStyle(
                fontSize: metrics.font(11),
                color: AppColors.textMuted,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            for (final TemplateBlock block in blocks)
              TemplateBlockRenderer(
                block: block,
                page: page,
                scale: scale,
                preview: true,
                fieldLabels: fieldLabels,
              ),
          if (showFooter && page.showPageNumbers) ...<Widget>[
            SizedBox(height: metrics.px(6)),
            Divider(
              color: AppColors.border,
              height: 1,
              thickness: metrics.px(0.3).clamp(0.5, 2),
            ),
            SizedBox(height: metrics.px(2)),
            Text(
              page.footerText.trim().isEmpty
                  ? 'Sayfa 1'
                  : page.footerText
                        .replaceAll('{page}', '1')
                        .replaceAll('{pages}', '1'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: metrics.font(9),
                color: AppColors.textMuted,
                fontFamily: page.fontFamily,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
