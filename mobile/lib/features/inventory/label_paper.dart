import 'package:flutter/material.dart';

enum LabelPaper {
  roll50('50 × 28.13 mm', 50, 28.13),
  address('1 × 3½ in', 25.4, 88.9),
  shipping('4 × 6 in', 101.6, 152.4),
  sheet('Full sheet · multiple labels'),
  custom('Custom label size');

  const LabelPaper(this.title, [this.width, this.height]);
  final String title;
  final double? width, height;
}

class LabelPaperSettings extends StatefulWidget {
  const LabelPaperSettings({
    super.key,
    required this.onChanged,
    required this.enabled,
  });
  final ValueChanged<Map<String, Object>?> onChanged;
  final bool enabled;
  static const initial = <String, Object>{
    'paper': 'label',
    'width_mm': 50.0,
    'height_mm': 28.13,
  };

  @override
  State<LabelPaperSettings> createState() => _LabelPaperSettingsState();
}

class _LabelPaperSettingsState extends State<LabelPaperSettings>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  LabelPaper paper = LabelPaper.roll50;
  bool inches = false;
  final width = TextEditingController(text: '50');
  final height = TextEditingController(text: '28.13');
  @override
  void dispose() {
    width.dispose();
    height.dispose();
    super.dispose();
  }

  double? parse(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));
  void report() {
    if (paper == LabelPaper.sheet) {
      widget.onChanged({'paper': 'sheet'});
      return;
    }
    final factor = inches ? 25.4 : 1.0;
    final w = paper.width ?? (parse(width.text) ?? 0) * factor;
    final h = paper.height ?? (parse(height.text) ?? 0) * factor;
    final valid =
        w.isFinite &&
        h.isFinite &&
        w >= 10 &&
        h >= 10 &&
        w <= 1000 &&
        h <= 1000;
    widget.onChanged(
      valid ? {'paper': 'label', 'width_mm': w, 'height_mm': h} : null,
    );
  }

  void changeUnits(bool value) {
    for (final field in [width, height]) {
      final n = parse(field.text);
      if (n != null) {
        field.text = (value ? n / 25.4 : n * 25.4).toStringAsFixed(6);
      }
    }
    setState(() => inches = value);
    report();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final unit = inches ? 'in' : 'mm';
    Widget dimension(String name, TextEditingController controller) => Expanded(
      child: TextField(
        controller: controller,
        enabled: widget.enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: '$name ($unit)'),
        onChanged: (_) => report(),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Print settings', style: Theme.of(context).textTheme.titleMedium),
        DropdownButtonFormField<LabelPaper>(
          initialValue: paper,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Paper or label size'),
          items: [
            for (final p in LabelPaper.values)
              DropdownMenuItem(value: p, child: Text(p.title)),
          ],
          onChanged: widget.enabled
              ? (p) {
                  if (p != null) {
                    setState(() => paper = p);
                    report();
                  }
                }
              : null,
        ),
        if (paper == LabelPaper.custom) ...[
          DropdownButtonFormField<bool>(
            initialValue: inches,
            decoration: const InputDecoration(labelText: 'Units'),
            items: const [
              DropdownMenuItem(value: false, child: Text('Millimeters')),
              DropdownMenuItem(value: true, child: Text('Inches')),
            ],
            onChanged: widget.enabled
                ? (v) {
                    if (v != null) changeUnits(v);
                  }
                : null,
          ),
          Row(
            children: [
              dimension('Width', width),
              const SizedBox(width: 12),
              dimension('Height', height),
            ],
          ),
          Text(
            inches
                ? 'Each side must be 0.394–39.37 in.'
                : 'Each side must be 10–1000 mm.',
          ),
        ],
        const SizedBox(height: 6),
        Text(
          paper == LabelPaper.sheet
              ? 'Choose your sheet size in the printer dialog.'
              : 'One label per page. Match the paper loaded in your printer.',
        ),
      ],
    );
  }
}
