import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef PaperSettings = Map<String, Object>;
typedef _Size = ({String id, String name, double width, double height});

const _rolls = <_Size>[
  (id: 'roll50', name: '50 × 28.13 mm', width: 50, height: 28.13),
  (id: 'square50', name: '50 × 50 mm', width: 50, height: 50),
  (id: 'address', name: '1 × 3½ in', width: 25.4, height: 88.9),
  (id: 'shipping', name: '4 × 6 in', width: 101.6, height: 152.4),
];
const _brother = <_Size>[
  (id: 'dk1209', name: 'Small address', width: 62, height: 29),
  (id: 'dk1201', name: 'Standard address', width: 90, height: 29),
  (id: 'dk1202', name: 'Shipping', width: 100, height: 62),
  (id: 'dk3235', name: 'Small removable', width: 54, height: 29),
];
String _mm(num n) => n == n.round() ? n.round().toString() : n.toString();

Future<PaperSettings?> chooseLabelPaper(
  BuildContext context, {
  required double layoutHeight,
  bool hasItems = true,
  PaperSettings? previous,
}) => showDialog<PaperSettings>(
  context: context,
  builder: (_) => _PaperPicker(
    ratio: 400 / layoutHeight,
    hasItems: hasItems,
    previous: previous,
  ),
);

Future<void> rememberLabelStock(PaperSettings paper) async {
  final id = paper['profile_id'];
  if (id == null) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    final rows =
        jsonDecode(prefs.getString(_PaperPickerState.storage) ?? '[]') as List;
    for (final row in rows) {
      if (row['id'] == id) row['last'] = paper['stock'];
    }
    await prefs.setString(_PaperPickerState.storage, jsonEncode(rows));
  } catch (_) {
    /* A print does not require writable preferences. */
  }
}

class _PaperPicker extends StatefulWidget {
  const _PaperPicker({
    required this.ratio,
    required this.hasItems,
    this.previous,
  });
  final double ratio;
  final bool hasItems;
  final PaperSettings? previous;
  @override
  State<_PaperPicker> createState() => _PaperPickerState();
}

class _PaperPickerState extends State<_PaperPicker> {
  String? mode, stock, error;
  Printer? device;
  bool inches = false, working = false;
  final width = TextEditingController(text: '50'),
      height = TextEditingController(text: '28.13');
  final profiles = <String, Map<String, dynamic>>{};
  static const storage = 'findez.labelPrinterProfiles.v1';
  String? fresh;
  DateTime? refreshedAt;
  final imported = TextEditingController();
  @override
  void initState() {
    super.initState();
    final old = widget.previous;
    mode = old?['mode'] as String?;
    stock = old?['manual_stock'] == true ? (old?['stock'] as String?) : null;
    if (old?['printer_id'] case final String url) {
      device = Printer(
        url: url,
        name: old?['printer_name'] as String?,
        model: old?['model'] as String?,
      );
    }
    if (stock == 'custom') {
      inches = old?['units'] == 'in';
      width.text = _mm((old!['width_mm'] as num) / (inches ? 25.4 : 1));
      height.text = _mm((old['height_mm'] as num) / (inches ? 25.4 : 1));
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final records = jsonDecode(prefs.getString(storage) ?? '[]') as List;
      if (!mounted) return;
      setState(() {
        for (final entry in records.cast<Map<String, dynamic>>()) {
          profiles[entry['id'] as String] = entry;
        }
      });
    } catch (_) {
      /* Presets also work without local storage. */
    }
  }

  @override
  void dispose() {
    width.dispose();
    height.dispose();
    imported.dispose();
    super.dispose();
  }

  Future<void> pick(String? value) async {
    if (value == 'nearby') {
      setState(() => working = true);
      try {
        final p = await Printing.pickPrinter(context: context);
        if (mounted && p != null) {
          setState(() {
            device = p;
            mode = 'device';
            stock = null;
            error = null;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(
            () => error =
                'Could not open the printer list. Choose a printer model below.',
          );
        }
      } finally {
        if (mounted) setState(() => working = false);
      }
    } else {
      setState(() {
        mode = value;
        stock = null;
        error = null;
      });
    }
  }

  Future<void> importProfile() async {
    try {
      const prefix = 'FindEZPrinter1.';
      final input = imported.text.trim();
      if (!input.startsWith(prefix) || input.length > 1000015) {
        throw const FormatException();
      }
      final record =
          jsonDecode(utf8.decode(base64.decode(input.substring(prefix.length))))
              as Map<String, dynamic>;
      bool named(dynamic v) =>
          v is String && v.trim().isNotEmpty && v.length <= 512;
      if (record['version'] != 1 ||
          !named(record['id']) ||
          !named(record['name']) ||
          record['sizes'] is! List) {
        throw const FormatException();
      }
      final sizes = record['sizes'] as List;
      if (sizes.length > 2048) throw const FormatException();
      final ids = <String>{};
      record['sizes'] = sizes
          .whereType<Map<String, dynamic>>()
          .where(
            (s) =>
                named(s['name']) &&
                named(s['id']) &&
                [
                  s['width'],
                  s['height'],
                ].every((n) => n is num && n.isFinite && n >= 1 && n <= 5000) &&
                ids.add(s['id']),
          )
          .toList();
      if ((record['sizes'] as List).isEmpty) throw const FormatException();
      final id = record['id'] as String;
      record['last'] = profiles[id]?['last'];
      final updated = {id: record, ...(Map.of(profiles)..remove(id))};
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        storage,
        jsonEncode(updated.values.take(12).toList()),
      );
      if (mounted) {
        setState(() {
          profiles[id] = record;
          fresh = id;
          refreshedAt = DateTime.now();
          mode = 'profile:$id';
          stock = null;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Paste the settings copied by FindEZ Print Setup.',
        );
      }
    }
  }

  List<num>? marginsFor(Map<String, dynamic>? media) {
    final m = media?['margins'];
    if (m is! List ||
        m.length != 4 ||
        !m.every((v) => v is num && v.isFinite && v >= 0)) {
      return null;
    }
    final values = m.cast<num>();
    return values[0] + values[2] < media!['height'] &&
            values[1] + values[3] < media['width']
        ? values
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final modeId = mode;
    final profile = modeId != null && modeId.startsWith('profile:')
        ? profiles[modeId.substring(8)]
        : null;
    final brother =
        modeId == 'brother' ||
        (modeId == 'device' &&
            RegExp(
              r'QL[ -]?820NWB',
              caseSensitive: false,
            ).hasMatch('${device?.name} ${device?.model}'));
    final generic = modeId == 'roll';
    final sizes = <_Size>[];
    final names = <String, String>{};
    String? suggested;
    final profileSizes =
        (profile?['sizes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    double score(_Size s) => math.log(s.width / s.height / widget.ratio).abs();
    if (profile != null) {
      for (final s in profileSizes) {
        final w = (s['width'] as num).toDouble(),
            h = (s['height'] as num).toDouble();
        sizes.add((
          id: s['id'],
          name: '${s['name']} · ${_mm(w)} × ${_mm(h)} mm',
          width: w,
          height: h,
        ));
      }
      final ready = profileSizes
          .where((s) => s['ready'] == true || s['ready'] == 1)
          .map((s) => s['id'])
          .toSet();
      final scores = {
        for (final s in profileSizes)
          s['id']: () {
            final m = marginsFor(s) ?? [0, 0, 0, 0];
            return math
                .log(
                  (s['width'] - m[1] - m[3]) /
                      (s['height'] - m[0] - m[2]) /
                      widget.ratio,
                )
                .abs();
          }(),
      };
      final last = sizes.where((s) => s.id == profile['last']).firstOrNull;
      final preferredIds = profileSizes
          .where((s) => s['preferred'] == true || s['preferred'] == 1)
          .map((s) => s['id'])
          .toSet();
      _Size closest(Iterable<_Size> choices) => choices.reduce((best, current) {
        final delta = scores[current.id]! - scores[best.id]!;
        if (delta.abs() < .00001) {
          return current.id == last?.id ||
                  (best.id != last?.id && preferredIds.contains(current.id))
              ? current
              : best;
        }
        return delta < 0 ? current : best;
      });
      final loaded = sizes.where((s) => ready.contains(s.id));
      if (fresh == profile['id'] &&
          DateTime.now().difference(refreshedAt!).inMinutes < 5 &&
          loaded.isNotEmpty) {
        suggested = closest(loaded).id;
      } else {
        suggested =
            last?.id ??
            sizes.where((s) => preferredIds.contains(s.id)).firstOrNull?.id ??
            closest(sizes).id;
      }
    } else if (brother || generic) {
      for (final s in brother ? _brother : _rolls) {
        final rotate = brother && widget.ratio < 1;
        final w = rotate ? s.height : s.width, h = rotate ? s.width : s.height;
        sizes.add((
          id: s.id,
          width: w,
          height: h,
          name: brother ? '${_mm(w)} × ${_mm(h)} mm · ${s.name}' : s.name,
        ));
      }
      sizes.sort((a, b) => score(a).compareTo(score(b)));
      suggested = sizes.first.id;
    } else if (modeId == 'sheet') {
      names.addAll({
        'sheet': 'Full sheet · printer default',
        'a4': 'A4 · 210 × 297 mm',
        'letter': 'US Letter · 8½ × 11 in',
      });
    } else if (modeId == 'system' || modeId == 'device') {
      names.addAll({
        'auto': 'Use printer paper size',
        'sheet': 'Full sheet · multiple labels',
        'a4': 'A4 · 210 × 297 mm',
        'letter': 'US Letter · 8½ × 11 in',
      });
      sizes.addAll(_rolls);
    }
    for (final s in sizes) {
      names[s.id] = s.id == suggested ? 'Suggested · ${s.name}' : s.name;
    }
    if (generic || modeId == 'system' || (modeId == 'device' && !brother)) {
      names['custom'] = 'Custom label size';
    }
    final id = names.containsKey(stock)
        ? stock
        : suggested ?? names.keys.firstOrNull;
    final size = sizes.where((s) => s.id == id).firstOrNull;
    final factor = inches ? 25.4 : 1.0;
    double custom(String text) =>
        (double.tryParse(text.trim().replaceAll(',', '.')) ?? 0) * factor;
    final w = size?.width ?? custom(width.text),
        h = size?.height ?? custom(height.text);
    final valid =
        id != null &&
        (profile != null ||
            id != 'custom' ||
            [w, h].every((n) => n.isFinite && n >= 10 && n <= 1000));
    final printers = {
      'brother': 'Brother QL-820NWB',
      'roll': 'Other label printer',
      'sheet': 'Sheet printer',
      'system': 'System print dialog',
      for (final p in profiles.values)
        'profile:${p['id']}': p['name'] as String,
      if (device != null) 'device': device!.name,
      if (Platform.isIOS) 'nearby': 'Choose an AirPrint printer…',
      'import': 'Import printer settings…',
    };
    return AlertDialog(
      title: const Text('Choose printer and size'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _menu(
            'Printer',
            printers.containsKey(mode) ? mode : null,
            printers,
            working ? null : pick,
          ),
          if (names.isNotEmpty) ...[
            const SizedBox(height: 12),
            _menu(
              'Paper or label size',
              id,
              names,
              (v) => setState(() => stock = v),
            ),
          ],
          if (mode == 'import') ...[
            TextField(
              controller: imported,
              decoration: const InputDecoration(
                labelText: 'Settings from Print Setup',
              ),
            ),
            TextButton(
              onPressed: importProfile,
              child: const Text('Use printer settings'),
            ),
          ],
          if (profile == null && id == 'custom') ...[
            _menu(
              'Units',
              inches ? 'in' : 'mm',
              {'mm': 'Millimeters', 'in': 'Inches'},
              (u) => setState(() {
                final next = u == 'in';
                for (final field in [width, height]) {
                  final n = double.tryParse(field.text);
                  if (n != null) {
                    field.text = (next ? n / 25.4 : n * 25.4).toStringAsFixed(
                      6,
                    );
                  }
                }
                inches = next;
              }),
            ),
            for (final entry in {'Width': width, 'Height': height}.entries)
              TextField(
                controller: entry.value,
                decoration: InputDecoration(
                  labelText: '${entry.key} (${inches ? 'in' : 'mm'})',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            if (!valid) const Text('Each side must be 10–1000 mm.'),
          ],
          if (names.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                brother || generic || profile != null
                    ? 'Match the dimensions on your roll, then confirm that size in the print dialog.'
                    : 'Confirm your printer and paper in the print dialog.',
              ),
            ),
          if (error != null) Text(error!),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: !valid
              ? null
              : () {
                  final sheet =
                      profile == null && ['a4', 'letter', 'sheet'].contains(id);
                  final automatic = profile == null && id == 'auto';
                  final media = profileSizes
                      .where((s) => s['id'] == id)
                      .firstOrNull;
                  final margins = marginsFor(media);
                  Navigator.pop(context, <String, Object>{
                    'mode': modeId!,
                    'stock': id,
                    'manual_stock': stock != null,
                    'units': inches ? 'in' : 'mm',
                    'paper': sheet
                        ? 'sheet'
                        : automatic
                        ? 'auto'
                        : 'label',
                    if (!sheet && !automatic) ...{
                      'width_mm': w,
                      'height_mm': h,
                    },
                    if (sheet && (id == 'a4' || id == 'letter'))
                      'sheet_size': id,
                    if (profile != null) 'profile_id': profile['id'],
                    if (margins != null) 'margins': margins,
                    if (modeId == 'device') ...{
                      'printer_id': device!.url,
                      'printer_name': device!.name,
                      'model': device!.model ?? '',
                    },
                  });
                },
          child: Text(widget.hasItems ? 'Continue to print' : 'Choose items'),
        ),
      ],
    );
  }

  Widget _menu(
    String title,
    String? value,
    Map<String, String> options,
    ValueChanged<String?>? change,
  ) => InputDecorator(
    decoration: InputDecoration(labelText: title),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        value: value,
        hint: Text('Choose a printer'),
        onChanged: change,
        items: [
          for (final e in options.entries)
            DropdownMenuItem(
              value: e.key,
              child: Text(
                e.value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    ),
  );
}
