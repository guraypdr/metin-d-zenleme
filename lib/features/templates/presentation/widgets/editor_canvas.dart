import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/template_document.dart';
import '../template_editor_controller.dart';
import 'template_page_view.dart';

/// Ortadaki A4 çalışma alanı: sayfa, blok sıralama ve yakınlaştırma.
class EditorCanvas extends StatefulWidget {
  const EditorCanvas({super.key});

  @override
  State<EditorCanvas> createState() => _EditorCanvasState();
}

class _EditorCanvasState extends State<EditorCanvas> {
  final ScrollController _scrollController = ScrollController();
  double _zoom = 1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TemplateEditorController controller = context
        .watch<TemplateEditorController>();
    final TemplatePageSettings page = controller.page;

    return ColoredBox(
      color: AppColors.backgroundAccent,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double available = math.max(160, constraints.maxWidth - 72);
          final double fit = (available / page.widthPx).clamp(0.25, 1.0);
          final double scale = (fit * _zoom).clamp(0.25, 1.0);

          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: Scrollbar(
                  controller: _scrollController,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(36, 30, 36, 56),
                    child: Center(
                      child: _PageSheet(controller: controller, scale: scale),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 16,
                child: _ZoomBar(
                  zoom: _zoom,
                  onChanged: (double value) {
                    setState(() => _zoom = value.clamp(0.5, 1.0));
                  },
                  onFit: () => setState(() => _zoom = 1),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PageSheet extends StatelessWidget {
  const _PageSheet({required this.controller, required this.scale});

  final TemplateEditorController controller;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final TemplatePageSettings page = controller.page;
    final TemplatePageMetrics metrics = TemplatePageMetrics(
      page: page,
      scale: scale,
    );
    final double pageWidth = page.widthPx * scale;
    final double pageHeight = page.heightPx * scale;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => controller.selectBlock(null),
      child: Container(
        width: pageWidth,
        constraints: BoxConstraints(minHeight: pageHeight),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x1A101828),
              blurRadius: 26,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _PageGuidePainter(
                    pageHeight: pageHeight,
                    color: AppColors.borderStrong,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                metrics.px(page.marginLeftMm),
                metrics.px(page.marginTopMm),
                metrics.px(page.marginRightMm),
                metrics.px(page.marginBottomMm),
              ),
              child: controller.blocks.isEmpty
                  ? _EmptyCanvas(metrics: metrics, pageHeight: pageHeight)
                  : _BlockList(controller: controller, scale: scale),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlockList extends StatelessWidget {
  const _BlockList({required this.controller, required this.scale});

  final TemplateEditorController controller;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final List<TemplateBlock> blocks = controller.blocks;
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      buildDefaultDragHandles: false,
      itemCount: blocks.length,
      onReorder: controller.moveBlock,
      proxyDecorator: (Widget child, int index, Animation<double> animation) {
        return Material(
          color: Colors.transparent,
          elevation: 10,
          borderRadius: BorderRadius.circular(6),
          shadowColor: const Color(0x33101828),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.primary),
            ),
            child: child,
          ),
        );
      },
      itemBuilder: (BuildContext context, int index) {
        final TemplateBlock block = blocks[index];
        return _EditableBlock(
          key: ValueKey<String>(block.id),
          controller: controller,
          block: block,
          index: index,
          scale: scale,
        );
      },
    );
  }
}

class _EditableBlock extends StatelessWidget {
  const _EditableBlock({
    super.key,
    required this.controller,
    required this.block,
    required this.index,
    required this.scale,
  });

  final TemplateEditorController controller;
  final TemplateBlock block;
  final int index;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final bool selected = controller.selectedBlockId == block.id;
    final int count = controller.blocks.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: selected ? const Color(0x0D4F46E5) : null,
        border: Border.all(
          color: selected ? AppColors.primary : Colors.transparent,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (selected)
            _BlockToolbar(
              controller: controller,
              block: block,
              index: index,
              count: count,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(1, 5, 3, 5),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      size: 14,
                      color: selected
                          ? AppColors.primary
                          : AppColors.borderStrong,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => controller.selectBlock(block.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: TemplateBlockRenderer(
                      block: block,
                      page: controller.page,
                      scale: scale,
                      fieldLabels: <String, String>{
                        for (final field in controller.fields)
                          field.key: field.label,
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlockToolbar extends StatelessWidget {
  const _BlockToolbar({
    required this.controller,
    required this.block,
    required this.index,
    required this.count,
  });

  final TemplateEditorController controller;
  final TemplateBlock block;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.only(left: AppSpacing.sm),
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        border: Border(bottom: BorderSide(color: Color(0x334F46E5))),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _typeLabel(block.type),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
                letterSpacing: 0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _ToolbarButton(
            icon: Icons.arrow_upward_rounded,
            tooltip: 'Yukarı taşı',
            onPressed: index > 0 ? controller.moveSelectedUp : null,
          ),
          _ToolbarButton(
            icon: Icons.arrow_downward_rounded,
            tooltip: 'Aşağı taşı',
            onPressed: index < count - 1 ? controller.moveSelectedDown : null,
          ),
          _ToolbarButton(
            icon: Icons.copy_rounded,
            tooltip: 'Bloğu kopyala',
            onPressed: () => controller.duplicateBlock(block.id),
          ),
          _ToolbarButton(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Bloğu sil',
            color: AppColors.danger,
            onPressed: () => controller.deleteBlock(block.id),
          ),
          const SizedBox(width: 2),
        ],
      ),
    );
  }

  String _typeLabel(TemplateBlockType type) {
    return switch (type) {
      TemplateBlockType.heading => 'Başlık',
      TemplateBlockType.paragraph => 'Paragraf',
      TemplateBlockType.field => 'Dinamik alan',
      TemplateBlockType.table => 'Tablo',
      TemplateBlockType.list => 'Liste',
      TemplateBlockType.decisions => 'Kararlar',
      TemplateBlockType.repeatable => 'Tekrarlı bölüm',
      TemplateBlockType.conditional => 'Koşullu içerik',
      TemplateBlockType.pageBreak => 'Sayfa sonu',
      TemplateBlockType.spacer => 'Boşluk',
      TemplateBlockType.divider => 'Ayraç',
      TemplateBlockType.unknown => 'Bilinmeyen blok',
    };
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 15),
        color: color ?? AppColors.primaryDark,
        style: IconButton.styleFrom(
          minimumSize: const Size(26, 26),
          maximumSize: const Size(26, 26),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

class _EmptyCanvas extends StatelessWidget {
  const _EmptyCanvas({required this.metrics, required this.pageHeight});

  final TemplatePageMetrics metrics;
  final double pageHeight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: math.max(220, pageHeight * 0.55),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: const Icon(
                Icons.post_add_rounded,
                color: AppColors.primary,
                size: 23,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Sayfa boş',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Soldaki blok paletinden eklemeye başlayın.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomBar extends StatelessWidget {
  const _ZoomBar({
    required this.zoom,
    required this.onChanged,
    required this.onFit,
  });

  final double zoom;
  final ValueChanged<double> onChanged;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0F101828),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: 'Uzaklaştır',
            onPressed: zoom <= 0.5 ? null : () => onChanged(zoom - 0.1),
            icon: const Icon(Icons.remove_rounded, size: 15),
            style: IconButton.styleFrom(
              minimumSize: const Size(26, 26),
              maximumSize: const Size(26, 26),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '${(zoom * 100).round()}%',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Yakınlaştır',
            onPressed: zoom >= 1 ? null : () => onChanged(zoom + 0.1),
            icon: const Icon(Icons.add_rounded, size: 15),
            style: IconButton.styleFrom(
              minimumSize: const Size(26, 26),
              maximumSize: const Size(26, 26),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 2),
          TextButton(
            onPressed: onFit,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 26),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              textStyle: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Sığdır'),
          ),
        ],
      ),
    );
  }
}

class _PageGuidePainter extends CustomPainter {
  const _PageGuidePainter({required this.pageHeight, required this.color});

  final double pageHeight;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (pageHeight <= 0) return;
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 0.8;
    double y = pageHeight;
    while (y < size.height - 2) {
      double x = 0;
      while (x < size.width) {
        final double end = math.min(x + 6, size.width);
        canvas.drawLine(Offset(x, y), Offset(end, y), paint);
        x += 12;
      }
      y += pageHeight;
    }
  }

  @override
  bool shouldRepaint(covariant _PageGuidePainter oldDelegate) {
    return oldDelegate.pageHeight != pageHeight || oldDelegate.color != color;
  }
}
