import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/template_document.dart';

/// Sayfa boyutu, kenar boşlukları ve tipografi ayarlarını düzenler.
Future<TemplatePageSettings?> showPageSettingsDialog(
  BuildContext context, {
  required TemplatePageSettings current,
}) {
  return showDialog<TemplatePageSettings>(
    context: context,
    builder: (BuildContext context) =>
        _PageSettingsDialog(initial: current),
  );
}

class _PageSettingsDialog extends StatefulWidget {
  const _PageSettingsDialog({required this.initial});

  final TemplatePageSettings initial;

  @override
  State<_PageSettingsDialog> createState() => _PageSettingsDialogState();
}

class _PageSettingsDialogState extends State<_PageSettingsDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TemplatePageSettings _draft = widget.initial;
  late final TextEditingController _top = _controller(
    widget.initial.marginTopMm,
  );
  late final TextEditingController _right = _controller(
    widget.initial.marginRightMm,
  );
  late final TextEditingController _bottom = _controller(
    widget.initial.marginBottomMm,
  );
  late final TextEditingController _left = _controller(
    widget.initial.marginLeftMm,
  );
  late final TextEditingController _footer = TextEditingController(
    text: widget.initial.footerText,
  );

  TextEditingController _controller(double value) {
    return TextEditingController(text: _format(value));
  }

  String _format(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _top.dispose();
    _right.dispose();
    _bottom.dispose();
    _left.dispose();
    _footer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<String> fonts = <String>{
      ...AppConstants.fontFamilies,
      _draft.fontFamily,
    }.toList(growable: false);

    return AlertDialog(
      title: const Text('Sayfa ayarları'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _draft.size,
                        decoration: const InputDecoration(
                          labelText: 'Sayfa boyutu',
                        ),
                        items: AppConstants.pageSizes
                            .map(
                              (String size) => DropdownMenuItem<String>(
                                value: size,
                                child: Text(
                                  size == 'A4' ? 'A4 (210 × 297 mm)' : 'Letter',
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (String? value) {
                          if (value == null) return;
                          setState(() => _draft = _draft.copyWith(size: value));
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Yatay',
                          style: TextStyle(fontSize: 13),
                        ),
                        subtitle: Text(
                          _draft.landscape ? 'Yatay yönlendirme' : 'Dikey',
                          style: const TextStyle(fontSize: 10.5),
                        ),
                        value: _draft.landscape,
                        onChanged: (bool value) {
                          setState(
                            () => _draft = _draft.copyWith(landscape: value),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'KENAR BOŞLUKLARI (mm)',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Color(0xFF98A2B3),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(child: _marginField('Üst', _top)),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: _marginField('Sağ', _right)),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: _marginField('Alt', _bottom)),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: _marginField('Sol', _left)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'METİN',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Color(0xFF98A2B3),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _draft.fontFamily,
                  decoration: const InputDecoration(labelText: 'Yazı tipi'),
                  items: fonts
                      .map(
                        (String font) => DropdownMenuItem<String>(
                          value: font,
                          child: Text(font),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (String? value) {
                    if (value == null) return;
                    setState(
                      () => _draft = _draft.copyWith(fontFamily: value),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: _draft.fontSizePt,
                        decoration: const InputDecoration(
                          labelText: 'Punto',
                        ),
                        items: const <double>[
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
                        ]
                            .map(
                              (double value) => DropdownMenuItem<double>(
                                value: value,
                                child: Text(_format(value)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (double? value) {
                          if (value == null) return;
                          setState(
                            () => _draft = _draft.copyWith(fontSizePt: value),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: _draft.lineHeight,
                        decoration: const InputDecoration(
                          labelText: 'Satır aralığı',
                        ),
                        items: const <double>[
                          1,
                          1.15,
                          1.3,
                          1.4,
                          1.5,
                          1.6,
                          1.75,
                          2,
                        ]
                            .map(
                              (double value) => DropdownMenuItem<double>(
                                value: value,
                                child: Text(value.toStringAsFixed(2)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (double? value) {
                          if (value == null) return;
                          setState(
                            () => _draft = _draft.copyWith(lineHeight: value),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Sayfa numarası göster',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: _draft.showPageNumbers,
                  onChanged: (bool value) {
                    setState(
                      () => _draft = _draft.copyWith(showPageNumbers: value),
                    );
                  },
                ),
                if (_draft.showPageNumbers)
                  TextFormField(
                    controller: _footer,
                    decoration: const InputDecoration(
                      labelText: 'Alt bilgi metni',
                      hintText: 'Tutanak Stüdyosu · Sayfa {page} / {pages}',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _apply,
          child: const Text('Uygula'),
        ),
      ],
    );
  }

  Widget _marginField(String label, TextEditingController controller) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
      ),
      validator: (String? value) {
        final double? parsed = double.tryParse(
          (value ?? '').replaceAll(',', '.'),
        );
        if (parsed == null || parsed < 5 || parsed > 60) {
          return '5–60';
        }
        return null;
      },
    );
  }

  void _apply() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final double top = double.parse(_top.text.replaceAll(',', '.'));
    final double right = double.parse(_right.text.replaceAll(',', '.'));
    final double bottom = double.parse(_bottom.text.replaceAll(',', '.'));
    final double left = double.parse(_left.text.replaceAll(',', '.'));
    Navigator.of(context).pop(
      _draft.copyWith(
        marginTopMm: top,
        marginRightMm: right,
        marginBottomMm: bottom,
        marginLeftMm: left,
        footerText: _footer.text.trim(),
      ),
    );
  }
}
