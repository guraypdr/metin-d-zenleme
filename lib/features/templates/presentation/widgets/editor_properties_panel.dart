import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/template_document.dart';
import '../template_editor_controller.dart';

/// Sağdaki özellik paneli. Seçili bloğun içerik ve görünüm ayarlarını
/// düzenler; seçim yoksa sayfa özetini gösterir.
class EditorPropertiesPanel extends StatelessWidget {
  const EditorPropertiesPanel({super.key, required this.onOpenPageSettings});

  final VoidCallback onOpenPageSettings;

  @override
  Widget build(BuildContext context) {
    final TemplateEditorController controller = context
        .watch<TemplateEditorController>();
    final TemplateBlock? block = controller.selectedBlock;

    return Container(
      width: 296,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.tune_rounded,
                  size: 17,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: Text(
                    'Özellikler',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (block != null)
                  Text(
                    _blockLabel(block.type),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: block == null
                ? _NoSelectionPanel(
                    controller: controller,
                    onOpenPageSettings: onOpenPageSettings,
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                    children: <Widget>[
                      _PanelSection(
                        title: 'İçerik',
                        child: _BlockContentEditor(
                          controller: controller,
                          block: block,
                        ),
                      ),
                      if (_supportsTypography(block.type))
                        _PanelSection(
                          title: 'Tipografi',
                          child: _TypographyEditor(
                            controller: controller,
                            block: block,
                          ),
                        ),
                      if (_supportsSpacing(block.type))
                        _PanelSection(
                          title: 'Boşluk ve aralık',
                          child: _SpacingEditor(
                            controller: controller,
                            block: block,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

String _blockLabel(TemplateBlockType type) {
  return switch (type) {
    TemplateBlockType.heading => 'Başlık',
    TemplateBlockType.paragraph => 'Paragraf',
    TemplateBlockType.field => 'Alan',
    TemplateBlockType.table => 'Tablo',
    TemplateBlockType.list => 'Liste',
    TemplateBlockType.decisions => 'Kararlar',
    TemplateBlockType.repeatable => 'Tekrar',
    TemplateBlockType.conditional => 'Koşul',
    TemplateBlockType.pageBreak => 'Sayfa sonu',
    TemplateBlockType.spacer => 'Boşluk',
    TemplateBlockType.divider => 'Ayraç',
    TemplateBlockType.unknown => 'Blok',
  };
}

bool _supportsTypography(TemplateBlockType type) {
  return type == TemplateBlockType.heading ||
      type == TemplateBlockType.paragraph ||
      type == TemplateBlockType.table ||
      type == TemplateBlockType.list ||
      type == TemplateBlockType.decisions;
}

bool _supportsSpacing(TemplateBlockType type) {
  return _supportsTypography(type) || type == TemplateBlockType.field;
}

class _PanelSection extends StatelessWidget {
  const _PanelSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _NoSelectionPanel extends StatelessWidget {
  const _NoSelectionPanel({
    required this.controller,
    required this.onOpenPageSettings,
  });

  final TemplateEditorController controller;
  final VoidCallback onOpenPageSettings;

  @override
  Widget build(BuildContext context) {
    final TemplatePageSettings page = controller.page;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.touch_app_outlined,
                size: 17,
                color: AppColors.primary,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Özelliklerini düzenlemek için sayfadaki bir bloğa tıklayın.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Text(
          'SAYFA',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _InfoRow(
          label: 'Boyut',
          value: '${page.size} · ${page.landscape ? 'Yatay' : 'Dikey'}',
        ),
        _InfoRow(
          label: 'Kenar boşlukları',
          value:
              '${_formatMm(page.marginTopMm)} / ${_formatMm(page.marginRightMm)}'
              ' / ${_formatMm(page.marginBottomMm)} / '
              '${_formatMm(page.marginLeftMm)} mm',
        ),
        _InfoRow(label: 'Yazı tipi', value: page.fontFamily),
        _InfoRow(
          label: 'Punto / aralık',
          value:
              '${_formatPt(page.fontSizePt)} pt · ${page.lineHeight.toStringAsFixed(2)}',
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: onOpenPageSettings,
          icon: const Icon(Icons.aspect_ratio_outlined, size: 16),
          label: const Text('Sayfa ayarları'),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Text(
          'İPUÇLARI',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const _Tip('Blokları sol taraftaki tutamaçtan sürükleyerek sıralayın.'),
        const _Tip('Ctrl+Z geri alır, Ctrl+Shift+Z yineler.'),
        const _Tip('Ctrl+S şablonu kaydeder.'),
        const _Tip('Sayfa sonu bloğu yeni sayfadan devam eder.'),
      ],
    );
  }

  String _formatMm(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);

  String _formatPt(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 4, color: AppColors.textMuted),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockContentEditor extends StatelessWidget {
  const _BlockContentEditor({required this.controller, required this.block});

  final TemplateEditorController controller;
  final TemplateBlock block;

  @override
  Widget build(BuildContext context) {
    switch (block.type) {
      case TemplateBlockType.heading:
      case TemplateBlockType.paragraph:
        return _TextEditor(
          controller: controller,
          block: block,
          label: block.type == TemplateBlockType.heading ? 'Başlık' : 'Metin',
          minLines: 2,
          maxLines: 8,
        );
      case TemplateBlockType.field:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue:
                  controller.fields.any(
                    (TemplateField field) => field.key == block.fieldKey,
                  )
                  ? block.fieldKey
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Dinamik alan',
                isDense: true,
              ),
              items: <DropdownMenuItem<String>>[
                for (final TemplateField field in controller.fields)
                  DropdownMenuItem<String>(
                    value: field.key,
                    child: Text('${field.label} · ${field.key}'),
                  ),
              ],
              onChanged: (String? value) {
                if (value != null) {
                  controller.updateBlock(
                    block.copyWith(fieldKey: value),
                    structural: true,
                  );
                }
              },
            ),
            if (controller.fields.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Önce sol panelden bir dinamik alan tanımlayın.',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ),
          ],
        );
      case TemplateBlockType.table:
        return _TableEditor(controller: controller, block: block);
      case TemplateBlockType.list:
        return _ItemsEditor(
          controller: controller,
          block: block,
          title: 'Maddeler',
        );
      case TemplateBlockType.decisions:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Otomatik numaralandır',
                style: TextStyle(fontSize: 12),
              ),
              value: block.autoNumbering,
              onChanged: (bool value) {
                controller.updateBlock(
                  block.copyWith(autoNumbering: value),
                  structural: true,
                );
              },
            ),
            TextFormField(
              key: ValueKey<String>(
                '${block.id}-prefix-${controller.revision}',
              ),
              initialValue: block.numberingPrefix,
              decoration: const InputDecoration(
                labelText: 'Numara ön eki',
                hintText: 'Karar',
              ),
              onChanged: (String value) {
                controller.updateBlock(
                  block.copyWith(numberingPrefix: value),
                  coalesceKey: 'prefix:${block.id}',
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _ItemsEditor(
              controller: controller,
              block: block,
              title: 'Karar metinleri',
            ),
          ],
        );
      case TemplateBlockType.spacer:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Yükseklik: ${block.heightMm.toStringAsFixed(1)} mm',
              style: const TextStyle(fontSize: 12),
            ),
            Slider(
              value: block.heightMm.clamp(2, 40),
              min: 2,
              max: 40,
              divisions: 38,
              onChanged: (double value) {
                controller.updateBlock(
                  block.copyWith(heightMm: value),
                  coalesceKey: 'spacer:${block.id}',
                );
              },
            ),
          ],
        );
      case TemplateBlockType.divider:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Kalınlık: ${block.thickness.toStringAsFixed(1)} mm',
              style: const TextStyle(fontSize: 12),
            ),
            Slider(
              value: block.thickness.clamp(0.2, 4),
              min: 0.2,
              max: 4,
              onChanged: (double value) {
                controller.updateBlock(
                  block.copyWith(thickness: value),
                  coalesceKey: 'divider:${block.id}',
                );
              },
            ),
          ],
        );
      case TemplateBlockType.pageBreak:
        return const Text(
          'Bu blok, sonraki içeriğin yeni sayfadan başlamasını sağlar. '
          'Sayfa sonu işaretini taşımak için yukarı/aşağı oklarını kullanın.',
          style: TextStyle(
            fontSize: 11.5,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        );
      case TemplateBlockType.repeatable:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: block.repeatSource,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tekrarlanacak veri',
                isDense: true,
              ),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(
                  value: 'participants',
                  child: Text('Katılımcılar'),
                ),
                DropdownMenuItem(
                  value: 'agendaItems',
                  child: Text('Gündem maddeleri'),
                ),
                DropdownMenuItem(value: 'decisions', child: Text('Kararlar')),
                DropdownMenuItem(
                  value: 'item.opinions',
                  child: Text('Görüşler'),
                ),
              ],
              onChanged: (String? value) {
                if (value != null) {
                  controller.updateBlock(
                    block.copyWith(repeatSource: value),
                    structural: true,
                  );
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: ValueKey<String>('${block.id}-empty-${controller.revision}'),
              initialValue: block.emptyText,
              decoration: const InputDecoration(
                labelText: 'Boş veri metni',
                isDense: true,
              ),
              onChanged: (String value) {
                controller.updateBlock(
                  block.copyWith(emptyText: value),
                  coalesceKey: 'repeat-empty:${block.id}',
                );
              },
            ),
          ],
        );
      case TemplateBlockType.conditional:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              key: ValueKey<String>(
                '${block.id}-condition-left-${controller.revision}',
              ),
              initialValue: block.condition.left,
              decoration: const InputDecoration(
                labelText: 'Karşılaştırılacak veri',
                hintText: 'fields.ALAN_ANAHTARI',
                isDense: true,
              ),
              onChanged: (String value) {
                controller.updateBlock(
                  block.copyWith(
                    condition: block.condition.copyWith(left: value),
                  ),
                  coalesceKey: 'condition-left:${block.id}',
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: block.condition.operator,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Koşul',
                isDense: true,
              ),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'isNotEmpty', child: Text('Boş değil')),
                DropdownMenuItem(value: 'isEmpty', child: Text('Boş')),
                DropdownMenuItem(value: 'isTrue', child: Text('Evet/doğru')),
                DropdownMenuItem(value: 'isFalse', child: Text('Hayır/yanlış')),
                DropdownMenuItem(value: 'equals', child: Text('Şuna eşit')),
                DropdownMenuItem(value: 'greaterThan', child: Text('Büyük')),
              ],
              onChanged: (String? value) {
                if (value != null) {
                  controller.updateBlock(
                    block.copyWith(
                      condition: block.condition.copyWith(operator: value),
                    ),
                    structural: true,
                  );
                }
              },
            ),
            if (block.condition.operator == 'equals' ||
                block.condition.operator == 'greaterThan')
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: TextFormField(
                  key: ValueKey<String>(
                    '${block.id}-condition-right-${controller.revision}',
                  ),
                  initialValue: block.condition.right ?? '',
                  decoration: const InputDecoration(
                    labelText: 'Karşılaştırma değeri',
                    isDense: true,
                  ),
                  onChanged: (String value) {
                    controller.updateBlock(
                      block.copyWith(
                        condition: block.condition.copyWith(right: value),
                      ),
                      coalesceKey: 'condition-right:${block.id}',
                    );
                  },
                ),
              ),
          ],
        );
      case TemplateBlockType.unknown:
        return const Text(
          'Bu blok türünün ayrıntılı düzenleyicisi Aşama 4’te etkinleşecek.',
          style: TextStyle(
            fontSize: 11.5,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        );
    }
  }
}

class _TextEditor extends StatefulWidget {
  const _TextEditor({
    required this.controller,
    required this.block,
    required this.label,
    required this.minLines,
    required this.maxLines,
  });

  final TemplateEditorController controller;
  final TemplateBlock block;
  final String label;
  final int minLines;
  final int maxLines;

  @override
  State<_TextEditor> createState() => _TextEditorState();
}

class _TextEditorState extends State<_TextEditor> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.block.text);
  }

  @override
  void didUpdateWidget(covariant _TextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.block.text != widget.block.text &&
        _textController.text != widget.block.text) {
      _textController.text = widget.block.text;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _insertField(String key) {
    final TextSelection selection = _textController.selection;
    final int start = selection.isValid
        ? selection.start
        : _textController.text.length;
    final int end = selection.isValid ? selection.end : start;
    final String token = '{{$key}}';
    final String updated = _textController.text.replaceRange(start, end, token);
    _textController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
    widget.controller.updateBlockText(widget.block.id, updated);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextFormField(
          key: ValueKey<String>(
            '${widget.block.id}-text-${widget.controller.revision}',
          ),
          controller: _textController,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          style: const TextStyle(fontSize: 12.5, height: 1.45),
          decoration: InputDecoration(
            labelText: widget.label,
            alignLabelWithHint: true,
            hintText: 'Metin yazın',
          ),
          onChanged: (String value) =>
              widget.controller.updateBlockText(widget.block.id, value),
        ),
        if (widget.controller.fields.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final TemplateField field in widget.controller.fields)
                ActionChip(
                  label: Text(
                    '+ ${field.label}',
                    style: const TextStyle(fontSize: 10.5),
                  ),
                  onPressed: () => _insertField(field.key),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TypographyEditor extends StatelessWidget {
  const _TypographyEditor({required this.controller, required this.block});

  final TemplateEditorController controller;
  final TemplateBlock block;

  static const List<double> _fontSizes = <double>[
    8,
    9,
    10,
    10.5,
    11,
    12,
    13,
    14,
    16,
    18,
    20,
    24,
    28,
    32,
  ];

  static const List<String> _colors = <String>[
    '#1B1F2A',
    '#475467',
    '#B42318',
    '#067647',
    '#175CD3',
    '#4F46E5',
    '#B54708',
  ];

  @override
  Widget build(BuildContext context) {
    final BlockStyle style = block.style;
    final double fontSize = style.fontSizePt ?? controller.page.fontSizePt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _CompactDropdown<double>(
                value: _fontSizes.contains(fontSize) ? fontSize : null,
                hint: '${fontSize.toStringAsFixed(1)} pt',
                items: _fontSizes,
                labelFor: (double value) =>
                    '${value == value.roundToDouble() ? value.round() : value} pt',
                onChanged: (double? value) {
                  if (value == null) return;
                  controller.updateBlockStyle(
                    block.id,
                    style.copyWith(fontSizePt: value),
                  );
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _ToggleIcon(
              icon: Icons.format_bold_rounded,
              tooltip: 'Kalın',
              selected: style.bold,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(bold: !style.bold),
              ),
            ),
            _ToggleIcon(
              icon: Icons.format_italic_rounded,
              tooltip: 'İtalik',
              selected: style.italic,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(italic: !style.italic),
              ),
            ),
            _ToggleIcon(
              icon: Icons.format_underlined_rounded,
              tooltip: 'Altı çizili',
              selected: style.underline,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(underline: !style.underline),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            _AlignButton(
              alignment: BlockAlignment.left,
              current: style.align,
              icon: Icons.format_align_left_rounded,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(align: BlockAlignment.left),
              ),
            ),
            _AlignButton(
              alignment: BlockAlignment.center,
              current: style.align,
              icon: Icons.format_align_center_rounded,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(align: BlockAlignment.center),
              ),
            ),
            _AlignButton(
              alignment: BlockAlignment.right,
              current: style.align,
              icon: Icons.format_align_right_rounded,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(align: BlockAlignment.right),
              ),
            ),
            _AlignButton(
              alignment: BlockAlignment.justify,
              current: style.align,
              icon: Icons.format_align_justify_rounded,
              onTap: () => controller.updateBlockStyle(
                block.id,
                style.copyWith(align: BlockAlignment.justify),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Renk',
          style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          children: <Widget>[
            for (final String color in _colors)
              _ColorDot(
                color: color,
                selected: style.color.toUpperCase() == color.toUpperCase(),
                onTap: () => controller.updateBlockStyle(
                  block.id,
                  style.copyWith(color: color),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SpacingEditor extends StatelessWidget {
  const _SpacingEditor({required this.controller, required this.block});

  final TemplateEditorController controller;
  final TemplateBlock block;

  static const List<double> _spaces = <double>[
    0,
    1,
    2,
    3,
    4,
    6,
    8,
    10,
    12,
    16,
    20,
  ];
  static const List<double> _lineHeights = <double>[
    1,
    1.15,
    1.3,
    1.4,
    1.5,
    1.6,
    1.75,
    2,
  ];

  @override
  Widget build(BuildContext context) {
    final BlockStyle style = block.style;
    final double lineHeight = style.lineHeight ?? controller.page.lineHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Önce (mm)',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _CompactDropdown<double>(
                    value: _spaces.contains(style.spaceBeforeMm)
                        ? style.spaceBeforeMm
                        : null,
                    hint: style.spaceBeforeMm.toStringAsFixed(1),
                    items: _spaces,
                    labelFor: (double value) => _number(value),
                    onChanged: (double? value) {
                      if (value == null) return;
                      controller.updateBlockStyle(
                        block.id,
                        style.copyWith(spaceBeforeMm: value),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Sonra (mm)',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _CompactDropdown<double>(
                    value: _spaces.contains(style.spaceAfterMm)
                        ? style.spaceAfterMm
                        : null,
                    hint: style.spaceAfterMm.toStringAsFixed(1),
                    items: _spaces,
                    labelFor: (double value) => _number(value),
                    onChanged: (double? value) {
                      if (value == null) return;
                      controller.updateBlockStyle(
                        block.id,
                        style.copyWith(spaceAfterMm: value),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Satır aralığı',
          style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        _CompactDropdown<double>(
          value: _lineHeights.contains(lineHeight) ? lineHeight : null,
          hint: lineHeight.toStringAsFixed(2),
          items: _lineHeights,
          labelFor: (double value) => value.toStringAsFixed(2),
          onChanged: (double? value) {
            if (value == null) return;
            controller.updateBlockStyle(
              block.id,
              style.copyWith(lineHeight: value),
            );
          },
        ),
      ],
    );
  }

  String _number(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
  }
}

class _TableEditor extends StatelessWidget {
  const _TableEditor({required this.controller, required this.block});

  final TemplateEditorController controller;
  final TemplateBlock block;

  @override
  Widget build(BuildContext context) {
    final List<List<String>> rows = block.tableRows;
    final int columnCount = rows.fold<int>(
      0,
      (int value, List<String> row) => row.length > value ? row.length : value,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            _MiniButton(
              label: 'Satır +',
              icon: Icons.add_rounded,
              onPressed: () => _addRow(rows, columnCount),
            ),
            _MiniButton(
              label: 'Sütun +',
              icon: Icons.add_rounded,
              onPressed: () => _addColumn(rows),
            ),
            _MiniButton(
              label: 'Satır −',
              icon: Icons.remove_rounded,
              onPressed: rows.length > 1 ? () => _removeRow(rows) : null,
            ),
            _MiniButton(
              label: 'Sütun −',
              icon: Icons.remove_rounded,
              onPressed: columnCount > 1 ? () => _removeColumn(rows) : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: _CheckRow(
                label: 'Başlık satırı',
                value: block.tableHeader,
                onChanged: (bool value) {
                  controller.updateBlock(
                    block.copyWith(tableHeader: value),
                    structural: true,
                  );
                },
              ),
            ),
            Expanded(
              child: _CheckRow(
                label: 'Kenarlık',
                value: block.tableBorder,
                onChanged: (bool value) {
                  controller.updateBlock(
                    block.copyWith(tableBorder: value),
                    structural: true,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (int r = 0; r < rows.length; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int c = 0; c < columnCount; c++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: c < columnCount - 1 ? AppSpacing.xs : 0,
                      ),
                      child: TextFormField(
                        key: ValueKey<String>(
                          '${block.id}-cell-$r-$c-${(c < rows[r].length ? rows[r][c] : '').hashCode}-${controller.revision}',
                        ),
                        initialValue: c < rows[r].length ? rows[r][c] : '',
                        style: const TextStyle(fontSize: 11.5),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 7,
                          ),
                          hintText: r == 0 && block.tableHeader
                              ? 'Başlık'
                              : 'Hücre',
                          hintStyle: const TextStyle(fontSize: 10.5),
                          suffixIcon: controller.fields.isEmpty
                              ? null
                              : PopupMenuButton<String>(
                                  tooltip: 'Hücreye dinamik alan ekle',
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(
                                    Icons.data_object_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  itemBuilder: (BuildContext context) {
                                    return <PopupMenuEntry<String>>[
                                      for (final TemplateField field
                                          in controller.fields)
                                        PopupMenuItem<String>(
                                          value: field.key,
                                          child: Text(
                                            field.label,
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                    ];
                                  },
                                  onSelected: (String key) => _insertCellField(
                                    rows,
                                    r,
                                    c,
                                    key,
                                    c < rows[r].length ? rows[r][c] : '',
                                  ),
                                ),
                        ),
                        onChanged: (String value) =>
                            _setCell(rows, r, c, value),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  void _setCell(List<List<String>> rows, int row, int column, String value) {
    final List<List<String>> updated = rows
        .map((List<String> item) => List<String>.of(item))
        .toList();
    while (updated.length <= row) {
      updated.add(<String>[]);
    }
    while (updated[row].length <= column) {
      updated[row].add('');
    }
    updated[row][column] = value;
    controller.updateBlock(
      block.copyWith(tableRows: updated),
      coalesceKey: 'cell:${block.id}:$row:$column',
    );
  }

  void _insertCellField(
    List<List<String>> rows,
    int row,
    int column,
    String key,
    String currentValue,
  ) {
    final String separator = currentValue.isEmpty || currentValue.endsWith(' ')
        ? ''
        : ' ';
    _setCell(rows, row, column, '$currentValue$separator{{$key}}');
  }

  void _addRow(List<List<String>> rows, int columnCount) {
    final List<List<String>> updated =
        rows.map((List<String> item) => List<String>.of(item)).toList()
          ..add(List<String>.filled(columnCount == 0 ? 2 : columnCount, ''));
    controller.updateBlock(
      block.copyWith(tableRows: updated),
      structural: true,
    );
  }

  void _addColumn(List<List<String>> rows) {
    final List<List<String>> updated = rows
        .map((List<String> item) => List<String>.of(item)..add(''))
        .toList();
    if (updated.isEmpty) updated.add(<String>['', '']);
    controller.updateBlock(
      block.copyWith(tableRows: updated),
      structural: true,
    );
  }

  void _removeRow(List<List<String>> rows) {
    final List<List<String>> updated =
        rows.map((List<String> item) => List<String>.of(item)).toList()
          ..removeLast();
    controller.updateBlock(
      block.copyWith(tableRows: updated),
      structural: true,
    );
  }

  void _removeColumn(List<List<String>> rows) {
    final List<List<String>> updated = rows.map((List<String> item) {
      final List<String> row = List<String>.of(item);
      if (row.isNotEmpty) row.removeLast();
      return row;
    }).toList();
    controller.updateBlock(
      block.copyWith(tableRows: updated),
      structural: true,
    );
  }
}

class _ItemsEditor extends StatelessWidget {
  const _ItemsEditor({
    required this.controller,
    required this.block,
    required this.title,
  });

  final TemplateEditorController controller;
  final TemplateBlock block;
  final String title;

  @override
  Widget build(BuildContext context) {
    final List<String> items = block.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (int i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    key: ValueKey<String>(
                      '${block.id}-item-$i-${controller.revision}',
                    ),
                    initialValue: items[i],
                    minLines: 1,
                    maxLines: 4,
                    style: const TextStyle(fontSize: 11.5, height: 1.4),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '${i + 1}. madde',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                    ),
                    onChanged: (String value) => _updateItem(items, i, value),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: 'Maddeyi sil',
                  onPressed: () => _removeItem(items, i),
                  icon: const Icon(Icons.close_rounded, size: 15),
                  color: AppColors.textMuted,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(28, 32),
                    maximumSize: const Size(28, 32),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        _MiniButton(
          label: 'Madde ekle',
          icon: Icons.add_rounded,
          onPressed: () => _addItem(items),
        ),
        if (block.type == TemplateBlockType.list) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          _CheckRow(
            label: 'Numaralı liste',
            value: block.ordered,
            onChanged: (bool value) {
              controller.updateBlock(
                block.copyWith(ordered: value),
                structural: true,
              );
            },
          ),
        ],
      ],
    );
  }

  void _updateItem(List<String> items, int index, String value) {
    final List<String> updated = List<String>.of(items)..[index] = value;
    controller.updateBlock(
      block.copyWith(items: updated),
      coalesceKey: 'item:${block.id}:$index',
    );
  }

  void _addItem(List<String> items) {
    controller.updateBlock(
      block.copyWith(items: <String>[...items, '']),
      structural: true,
    );
  }

  void _removeItem(List<String> items, int index) {
    final List<String> updated = List<String>.of(items)..removeAt(index);
    controller.updateBlock(block.copyWith(items: updated), structural: true);
  }
}

class _CompactDropdown<T> extends StatelessWidget {
  const _CompactDropdown({
    required this.value,
    required this.items,
    required this.labelFor,
    required this.onChanged,
    this.hint,
  });

  final T? value;
  final List<T> items;
  final String Function(T value) labelFor;
  final ValueChanged<T?> onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
          icon: const Icon(Icons.expand_more_rounded, size: 16),
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          items: <DropdownMenuItem<T>>[
            for (final T item in items)
              DropdownMenuItem<T>(value: item, child: Text(labelFor(item))),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _ToggleIcon extends StatelessWidget {
  const _ToggleIcon({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          width: 30,
          height: 34,
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _AlignButton extends StatelessWidget {
  const _AlignButton({
    required this.alignment,
    required this.current,
    required this.icon,
    required this.onTap,
  });

  final BlockAlignment alignment;
  final BlockAlignment current;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool selected = alignment == current;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          width: 34,
          height: 30,
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color parsed = _parse(color);
    return Tooltip(
      message: color,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: parsed,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.primary : Colors.white,
              width: selected ? 2 : 1,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0x1A101828), blurRadius: 3),
            ],
          ),
        ),
      ),
    );
  }

  Color _parse(String value) {
    final String cleaned = value.replaceAll('#', '');
    final int? parsed = int.tryParse(
      cleaned.length == 6 ? 'FF$cleaned' : cleaned,
      radix: 16,
    );
    return parsed == null ? AppColors.textPrimary : Color(parsed);
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: (bool? next) => onChanged(next ?? false),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
