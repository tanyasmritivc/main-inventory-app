import 'dart:convert';
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/api_client.dart';
import 'label_paper.dart';
import 'package:printing/printing.dart';

typedef LabelMap = Map<String, dynamic>;

class LabelContent {
  const LabelContent(this.url, this.values);
  final String url;
  final Map<String, String> values;
  factory LabelContent.item(InventoryItem item, String space, String url) =>
      LabelContent(url, {
        'name': item.name,
        'space': space,
        'part': item.partNumber ?? '',
        'quantity': item.quantity.toString(),
        'category': item.category,
        'barcode': item.barcode ?? '',
      });

  QrImage get qr => QrImage(
    QrCode.fromData(data: url, errorCorrectLevel: QrErrorCorrectLevel.M),
  );

  LabelMap get previewQr {
    final matrix = qr, n = matrix.moduleCount, path = StringBuffer();
    for (int row = 0; row < n; row++) {
      for (int column = 0; column < n; column++) {
        if (matrix.isDark(row, column)) {
          path.write('M${column + 4} ${row + 4}h1v1h-1z');
        }
      }
    }
    return {
      'viewBox': '0 0 ${n + 8} ${n + 8}',
      'body':
          '<rect width="100%" height="100%" fill="white"/><path fill="black" d="$path"/>',
    };
  }
}

class LabelLibrary {
  LabelLibrary(this.data);
  final LabelMap data;
  bool assignmentChanged = false;
  String? printTemplateId;
  Iterable<LabelMap> get templates =>
      (data['templates'] as List).cast<LabelMap>();
  static Future<LabelLibrary> load({String? account}) async {
    final client = Supabase.instance.client;
    if (account != null && client.auth.currentUser?.id != account) {
      throw StateError('Account changed');
    }
    final result = LabelMap.from(await client.rpc('my_label_library') as Map);
    if (account != null && client.auth.currentUser?.id != account) {
      throw StateError('Account changed');
    }
    return LabelLibrary(result);
  }

  LabelMap? record(String? id) =>
      templates.where((t) => t['id'] == id).firstOrNull;

  LabelMap? assigned(String? item, String? space) {
    final assignments = data['assignments'] as Map;
    final itemId = item == null ? null : assignments['item:$item'];
    final spaceId = space == null ? null : assignments['space:$space'];
    final order = data['assignmentOrder'] as Map? ?? const {};
    final newerSpace =
        (order['space:$space'] ?? 0) > (order['item:$item'] ?? 0);
    return record(spaceId != null && newerSpace ? spaceId : itemId ?? spaceId);
  }

  LabelMap? layout(String? item, String? space) =>
      assigned(item, space)?['layout'] as LabelMap?;
}

LabelMap labelTarget(String key, String label, Iterable<String> ids) => {
  'key': key,
  'label': label,
  'ids': ids.toList(),
};
Future<LabelLibrary?> editLabel(
  BuildContext context,
  LabelContent content,
  List<LabelMap> targets, {
  String? active,
  List<LabelContent> samples = const [],
}) => Navigator.push<LabelLibrary>(
  context,
  MaterialPageRoute(
    builder: (_) => _Designer(content, targets, active, samples),
  ),
);

class _Designer extends StatefulWidget {
  const _Designer(this.content, this.targets, this.active, this.samples);
  final List<LabelContent> samples;
  final String? active;
  final LabelContent content;
  final List<LabelMap> targets;
  @override
  State<_Designer> createState() => _DesignerState();
}

class _DesignerState extends State<_Designer> {
  WebViewController? web;
  LabelLibrary? library;
  bool failed = false, writing = false, leaving = false;
  final account = Supabase.instance.client.auth.currentUser?.id;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => failed = false);
    try {
      library = await LabelLibrary.load(account: account);
      final code = await rootBundle.loadString('assets/labels/label-design.js');
      final stockControls = await rootBundle.loadString(
        'assets/labels/stock-controls.js',
      );
      final icons = await rootBundle.loadString('assets/labels/controls.html');
      if (!mounted) return;
      final dark = Theme.of(context).brightness == Brightness.dark;
      final setup = {
        'library': library!.data,
        'active': widget.active,
        'values': widget.content.values,
        'qr': widget.content.previewQr,
        'targets': widget.targets,
        'sampleCount': math.max(1, widget.samples.length),
      };
      // Encode user text as data, never as script or markup.
      final encoded = base64Encode(utf8.encode(jsonEncode(setup)));
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.addJavaScriptChannel(
        'Labels',
        onMessageReceived: (m) => change(controller, m.message),
      );
      await controller.addJavaScriptChannel(
        'LabelPreview',
        onMessageReceived: (m) async {
          final request = jsonDecode(m.message) as List;
          final token = request[0] as int, index = request[1] as int;
          if (!mounted || index < 0 || index >= widget.samples.length) return;
          final sample = widget.samples[index];
          final payload = jsonEncode({
            'values': sample.values,
            'qr': sample.previewQr,
          });
          await controller.runJavaScript(
            'window.resolvePreview($token,$payload)',
          );
        },
      );
      await controller.addJavaScriptChannel(
        'LabelPrint',
        onMessageReceived: (message) {
          final next = library;
          if (!mounted ||
              leaving ||
              next == null ||
              next.record(message.message) == null ||
              account != Supabase.instance.client.auth.currentUser?.id) {
            return;
          }
          next.printTemplateId = message.message;
          finish();
        },
      );
      await controller.addJavaScriptChannel(
        'LabelPrinter',
        onMessageReceived: (message) async {
          if (!mounted || writing || leaving || account == null) return;
          final stock = jsonDecode(message.message) as Map;
          final result = await chooseLabelPaper(
            context,
            account: account!,
            layoutHeight: 400 * stock['height'] / stock['width'],
          );
          if (!mounted ||
              result == null ||
              account != Supabase.instance.client.auth.currentUser?.id) {
            return;
          }
          final next = {
            'width': result['width_mm'],
            'height': result['height_mm'],
            if (result['margins'] != null) 'margins': result['margins'],
            if (result['profile_id'] != null || result['printer_id'] != null)
              'printer': result['profile_id'] ?? result['printer_id'],
            if (result['stock'] != null) 'media': result['stock'],
          };
          await controller.runJavaScript(
            'window.applyPrinterStock(${jsonEncode(next)})',
          );
        },
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              request.url == 'about:blank' ||
                  request.url.startsWith('data:text/html')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onWebResourceError: (e) {
            if (mounted && e.isForMainFrame == true) {
              setState(() => failed = true);
            }
          },
        ),
      );
      await controller.loadHtmlString(
        '''<!doctype html><html class="${dark ? 'dark' : ''}"><head><meta name="viewport" content="width=device-width, initial-scale=1">
      <meta name="color-scheme" content="light dark"><style>html,body{margin:0;height:100%;background:var(--ld-surface);color:var(--ld-text)}
      body{display:flex;flex-direction:column}
      [slot=stock]{padding:12px 0;border-bottom:1px solid var(--ld-line);font:14px system-ui}
      [slot=stock] label{display:grid;gap:5px;margin:6px 0}
      [slot=stock] select,[slot=stock] input,[slot=stock] button{min-width:0;max-width:100%;padding:8px;border-radius:8px;border:1px solid var(--ld-edge);background:var(--ld-input);color:var(--ld-text);font:inherit}
      [slot=stock] [hidden]{display:none}
      :root{color-scheme:light;--ld-surface:#fff;--ld-panel:#fafafa;--ld-input:#f2f2f3;--ld-well:#f5f5f6;--ld-line:#dedee1;--ld-edge:#94949b;--ld-text:#171719;--ld-secondary:#52525b;--ld-quiet:#65656e;--ld-delete:#b42324}
      :root.dark{color-scheme:dark;--ld-surface:#18181a;--ld-panel:#141416;--ld-input:#222225;--ld-well:#111113;--ld-line:#2a2a2d;--ld-edge:#6e6e75;--ld-text:#f7f5f1;--ld-secondary:#a8a8ae;--ld-quiet:#8c8c93;--ld-delete:#ff6b6b}</style></head><body><main></main><template id="icons">$icons</template><script type="module">
      $code
      $stockControls
      const setup=JSON.parse(new TextDecoder().decode(Uint8Array.from(atob("$encoded"),c=>c.charCodeAt(0))));
      let previewToken=0;
      const pending=new Map();
      window.resolvePreview=(token,sample)=>{pending.get(token)?.(sample);pending.delete(token);};
      setup.sampleAt=index=>new Promise(resolve=>{
        const token=++previewToken;pending.set(token,resolve);
        LabelPreview.postMessage(JSON.stringify([token,index]));
      });
      setup.onUseForPrinting=id=>LabelPrint.postMessage(id);
      installStockControls(document.querySelector("main"),setup);
      window.editor=createDesigner(document.querySelector("main"),setup,change=>new Promise((resolve,reject)=>{
        window.labelReply=(value,error)=>error?reject(new Error(error)):resolve(value);
        Labels.postMessage(JSON.stringify(change));
      }));
      const root=document.querySelector("main").shadowRoot;
      for(const icon of document.querySelector("#icons").content.children)root.getElementById(icon.dataset.control)?.prepend(icon.cloneNode(true));
      </script></body></html>''',
      );
      if (mounted) setState(() => web = controller);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> change(WebViewController sender, String message) async {
    if (writing || !mounted) return;
    setState(() => writing = true);
    try {
      final client = Supabase.instance.client;
      if (account == null || client.auth.currentUser?.id != account) {
        throw StateError('Account changed');
      }
      final m = jsonDecode(message) as Map;
      if (m['action'] == 'save') {
        await client.rpc(
          'save_label_template',
          params: {
            'p_id': m['id'],
            'p_name': m['name'],
            'p_layout': m['layout'],
            'p_revision': m['revision'],
          },
        );
      } else if (m['action'] == 'apply') {
        final allowed = widget.targets.expand((t) => t['ids'] as List).toSet();
        if (!(m['targets'] as List).every(allowed.contains)) {
          throw StateError('Selection changed');
        }
        await client.rpc(
          'apply_label_template',
          params: {'p_id': m['id'], 'p_targets': m['targets']},
        );
      } else {
        throw StateError('Unknown change');
      }
      final changed =
          library?.assignmentChanged == true || m['action'] == 'apply';
      library = await LabelLibrary.load(account: account);
      library!.assignmentChanged = changed;
      if (mounted) {
        setState(() => writing = false);
        await sender.runJavaScript(
          'window.labelReply(${jsonEncode(library!.data)},null)',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => writing = false);
        await sender.runJavaScript(
          "window.labelReply(null,'Could not sync changes. Reopen the designer to load the latest version.')",
        );
      }
    }
  }

  Future<void> close() async {
    if (writing || leaving) return;
    final dirty = await web?.runJavaScriptReturningResult(
      'Boolean(window.editor?.dirty())',
    );
    if (!mounted) return;
    if (dirty.toString() == 'true') {
      final discard = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Discard unsaved changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    finish();
  }

  void finish() {
    setState(() => leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, library);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope<LabelLibrary>(
    canPop: leaving,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) close();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Label template maker'),
        leading: BackButton(onPressed: close),
      ),
      body: SafeArea(
        child: failed
            ? Center(
                child: TextButton(
                  onPressed: load,
                  child: const Text('Could not load templates. Retry'),
                ),
              )
            : web == null
            ? const Center(child: CircularProgressIndicator())
            : WebViewWidget(controller: web!),
      ),
    ),
  );
}

const defaultPrintLayout = {
  'height': 200,
  'fields': [
    {'kind': 'qr', 'x': 0.03, 'y': 0.18, 'size': 126, 'text': ''},
    {'kind': 'name', 'x': 0.39, 'y': 0.06, 'size': 23, 'text': ''},
    {'kind': 'space', 'x': 0.39, 'y': 0.84, 'size': 16, 'text': ''},
  ],
};

// The editor and the native print painter both wrap words first, then break
// oversized tokens at grapheme boundaries. Line spacing is in label units.
List<String> wrapLabelText(
  String value,
  double width,
  double Function(String) measure,
) {
  final lines = <String>[];
  for (final paragraph in value.split(RegExp(r'\r\n?|\n'))) {
    var line = '';
    for (final match in RegExp(r'\S+', unicode: true).allMatches(paragraph)) {
      final word = match.group(0)!;
      final next = line.isEmpty ? word : '$line $word';
      if (measure(next) <= width) {
        line = next;
        continue;
      }
      if (line.isNotEmpty) lines.add(line);
      line = word;
      if (measure(word) <= width) continue;
      line = '';
      for (final part in word.characters) {
        if (line.isNotEmpty && measure(line + part) > width) {
          lines.add(line);
          line = '';
        }
        line += part;
      }
    }
    lines.add(line);
  }
  return lines;
}

class LabelPainter extends CustomPainter {
  LabelPainter(this.layout, this.content, {LabelStock? stock})
    : stock = stock ?? LabelStock.fromLayout(layout);
  final LabelStock stock;
  final LabelMap layout;
  final LabelContent content;
  @override
  void paint(Canvas canvas, Size size) {
    final width = stock.width - stock.margins.horizontal;
    final h = 400 * (stock.height - stock.margins.vertical) / width;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.save();
    canvas.scale(size.width / stock.width, size.height / stock.height);
    canvas.translate(stock.margins.left, stock.margins.top);
    canvas.scale(width / 400);
    canvas.clipRect(Rect.fromLTWH(0, 0, 400, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, 400, h), Paint()..color = Colors.white);
    final ink = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (final field in layout['fields'] as List) {
      final f = field as Map;
      if (f['shape'] != null) {
        _paintShape(canvas, f, h);
        continue;
      }
      final kind = f['kind'],
          sz = math.min(
            (f['size'] as num).toDouble(),
            kind == 'qr' ? h : h / 1.25,
          );
      final storedWidth = f['width'];
      final fixedWidth = storedWidth is num && storedWidth.isFinite
          ? storedWidth.clamp(20, 400).toDouble()
          : null;
      final x = ((f['x'] as num) * 400)
          .clamp(0, 400 - (kind == 'qr' ? sz : fixedWidth ?? 20))
          .toDouble();
      final y = ((f['y'] as num) * h)
          .clamp(0, math.max(0.0, h - (kind == 'qr' ? sz : sz * 1.25)))
          .toDouble();
      if (kind == 'qr') {
        final qr = content.qr, n = qr.moduleCount, step = sz / (n + 8);
        canvas.drawRect(
          Rect.fromLTWH(x, y, sz, sz),
          Paint()..color = Colors.white,
        );
        for (int row = 0; row < n; row++) {
          for (int col = 0; col < n; col++) {
            if (qr.isDark(row, col)) {
              canvas.drawRect(
                Rect.fromLTWH(
                  x + (col + 4) * step,
                  y + (row + 4) * step,
                  step,
                  step,
                ),
                ink,
              );
            }
          }
        }
      } else {
        final value = kind == 'text' ? f['text'] : content.values[kind];
        final style = TextStyle(
          fontFamily: 'Arial',
          fontWeight: f['bold'] == true ? FontWeight.bold : FontWeight.normal,
          color: Colors.black,
          fontSize: sz,
        );
        final text = TextPainter(textDirection: TextDirection.ltr);
        double measure(String line) {
          text.text = TextSpan(text: line, style: style);
          text.layout();
          return text.computeLineMetrics().firstOrNull?.width ?? 0;
        }

        final lines = wrapLabelText(
          value?.toString() ?? '',
          fixedWidth ?? 400 - x,
          measure,
        );
        for (var i = 0; i < lines.length; i++) {
          final top = y + i * sz * 1.25;
          if (top >= h) break;
          measure(lines[i]);
          final baseline = text.computeDistanceToActualBaseline(
            TextBaseline.alphabetic,
          );
          text.paint(canvas, Offset(x, top + sz - baseline));
        }
        text.dispose();
      }
    }
    canvas.restore();
  }

  // Uses the same 400-unit printable area as the SVG template editor.
  void _paintShape(Canvas canvas, Map field, double height) {
    final shape = field['shape'];
    final stroke = math.min((field['stroke'] as num).toDouble(), height);
    final width = shape == 'vertical'
        ? stroke
        : (field['width'] as num).toDouble();
    final boxHeight = shape == 'horizontal'
        ? stroke
        : (field['heightFraction'] as num) * height;
    final left = ((field['x'] as num) * 400).clamp(0.0, 400 - width).toDouble();
    final top = ((field['y'] as num) * height)
        .clamp(0.0, height - boxHeight)
        .toDouble();
    final rect = Rect.fromLTWH(left, top, width, boxHeight.toDouble());
    final paint = Paint()..color = const Color(0xff111111);
    if (shape == 'border') {
      final weight = math.min(stroke, math.min(width, rect.height) / 2);
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = weight;
      final inside = rect.deflate(weight / 2);
      final radius = (field['radius'] as num).toDouble();
      canvas.drawRRect(
        RRect.fromRectXY(
          inside,
          math.min(radius, inside.width / 2),
          math.min(radius, inside.height / 2),
        ),
        paint,
      );
    } else {
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(LabelPainter old) =>
      layout != old.layout || content != old.content;
}

class LabelStock {
  const LabelStock(
    this.width,
    this.height,
    this.margins, {
    this.printer,
    this.media,
  });
  final double width, height;
  final EdgeInsets margins;
  final String? printer, media;

  factory LabelStock.fromLayout(LabelMap? layout) {
    final paper = layout?['paper'] as Map?;
    final shape = layout?['height'];
    final width =
        (paper?['width'] as num?)?.toDouble() ?? (shape == 600 ? 28.13 : 50.0);
    final height =
        (paper?['height'] as num?)?.toDouble() ??
        (shape == 200 || shape == null ? 28.13 : 50.0);
    final m = (paper?['margins'] as List?)?.cast<num>();
    final inset = math.min(1.0, math.min(width, height) * .04);
    final margins = m == null
        ? EdgeInsets.all(inset)
        : EdgeInsets.fromLTRB(
            m[3].toDouble(),
            m[0].toDouble(),
            m[1].toDouble(),
            m[2].toDouble(),
          );
    if (!width.isFinite ||
        !height.isFinite ||
        width < 1 ||
        height < 1 ||
        width > 5000 ||
        height > 5000 ||
        !margins.isNonNegative ||
        !(width > margins.horizontal && height > margins.vertical)) {
      throw const FormatException('Invalid label dimensions.');
    }
    return LabelStock(
      width,
      height,
      margins,
      printer: paper?['printer'] as String?,
      media: paper?['media'] as String?,
    );
  }

  PdfPageFormat get page => PdfPageFormat(
    width * PdfPageFormat.mm,
    height * PdfPageFormat.mm,
    marginAll: 0,
  );
  PaperSettings get settings => {
    'paper': 'label',
    'width_mm': width,
    'height_mm': height,
    if (printer != null) 'profile_id': printer!,
    if (printer != null &&
        ['ipp', 'ipps'].contains(Uri.tryParse(printer!)?.scheme))
      'printer_id': printer!,
    if (media != null) 'stock': media!,
  };

  static LabelStock forBatch(Iterable<LabelMap?> layouts) {
    LabelStock? chosen;
    for (final layout in layouts.whereType<LabelMap>()) {
      final stock = LabelStock.fromLayout(layout);
      if (chosen != null &&
          (stock.width != chosen.width ||
              stock.height != chosen.height ||
              stock.margins != chosen.margins)) {
        throw const FormatException(
          'These templates use different label sizes. Choose matching label sizes in the template maker, or print each size separately.',
        );
      }
      chosen ??= stock;
    }
    return chosen ?? LabelStock.fromLayout(null);
  }
}

Future<Uint8List> renderLabelPng(
  LabelMap layout,
  LabelContent content, {
  LabelStock? stock,
}) async {
  final paper = stock ?? LabelStock.fromLayout(layout);
  final pxPerMm = math.min(24.0, 2400 / math.max(paper.width, paper.height));
  final size = Size(
    (paper.width * pxPerMm).roundToDouble().clamp(1, 2400),
    (paper.height * pxPerMm).roundToDouble().clamp(1, 2400),
  );
  final rec = ui.PictureRecorder();
  LabelPainter(layout, content, stock: paper).paint(Canvas(rec), size);
  final picture = rec.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

Future<Uint8List> labelDocument(
  List<(LabelMap, LabelContent)> rows,
  LabelStock stock,
) async {
  final document = pw.Document();
  for (final (layout, content) in rows) {
    final image = pw.MemoryImage(
      await renderLabelPng(layout, content, stock: stock),
    );
    document.addPage(
      pw.Page(
        pageFormat: stock.page,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(
          image,
          width: stock.page.width,
          height: stock.page.height,
          fit: pw.BoxFit.fill,
        ),
      ),
    );
  }
  return document.save();
}

class SavedLabelStatus extends StatelessWidget {
  const SavedLabelStatus(this.stock, {super.key});
  final LabelStock stock;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check, size: 18, color: Colors.green),
        const SizedBox(width: 4),
        Text(
          'Saved · ${double.parse(stock.width.toStringAsFixed(2))} × ${double.parse(stock.height.toStringAsFixed(2))} mm',
        ),
      ],
    ),
  );
}

/// Keeps the editor outside the capture boundary used by PNG share and bin printing.
class EditableLabelCard extends StatefulWidget {
  const EditableLabelCard({
    super.key,
    required this.captureKey,
    required this.content,
    required this.original,
    this.item,
    this.space,
  });
  final GlobalKey captureKey;
  final LabelContent content;
  final Widget original;
  final String? item, space;
  @override
  State<EditableLabelCard> createState() => EditableLabelCardState();
}

class EditableLabelCardState extends State<EditableLabelCard> {
  LabelLibrary? library;
  bool failed = false, printing = false;
  String? savedId;
  LabelMap? get layout => library?.layout(widget.item, widget.space);

  Future<void> printCard() async {
    if (printing) return;
    if (library == null) {
      await load();
      if (!mounted || printing) return;
      if (library == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load the label. Try again.')),
        );
        return;
      }
    }
    setState(() => printing = true);
    try {
      final account = Supabase.instance.client.auth.currentUser?.id;
      final latest = await LabelLibrary.load(account: account);
      if (!mounted) return;
      final previous = library?.assigned(widget.item, widget.space);
      final current = latest.assigned(widget.item, widget.space);
      setState(() => library = latest);
      if (previous?['id'] != current?['id'] ||
          previous?['revision'] != current?['revision']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The saved layout changed. Review the updated preview and print again.',
            ),
          ),
        );
        return;
      }
      final design = layout, stock = LabelStock.fromLayout(design);
      final chosen = stock.settings;
      final name = widget.content.values['name'] ?? 'Label';
      final boundary =
          widget.captureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Label unavailable');
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) throw StateError('Label unavailable');
      final png = bytes.buffer.asUint8List();
      if (Platform.isIOS) {
        final result = await const MethodChannel('com.findez.app/item-labels')
            .invokeMethod('print', {
              ...chosen,
              'space': name,
              'bin_image': png,
              if (design != null)
                'document': await labelDocument([
                  (design, widget.content),
                ], stock),
            });
        if (result != null) await rememberLabelStock(chosen, account);
      } else {
        final completed = await Printing.layoutPdf(
          name: name,
          format: stock.page,
          dynamicLayout: false,
          onLayout: (page) async {
            if (design != null) {
              return labelDocument([(design, widget.content)], stock);
            }
            final pdf = pw.Document();
            pdf.addPage(
              pw.Page(
                pageFormat: stock.page,
                margin: const pw.EdgeInsets.all(3),
                build: (_) => pw.Center(
                  child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain),
                ),
              ),
            );
            return pdf.save();
          },
        );
        if (completed) await rememberLabelStock(chosen, account);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not print this label. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => printing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final next = await LabelLibrary.load();
      if (mounted) {
        setState(() {
          library = next;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = this.layout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: widget.captureKey,
          child: layout == null
              ? widget.original
              : AspectRatio(
                  aspectRatio:
                      LabelStock.fromLayout(layout).width /
                      LabelStock.fromLayout(layout).height,
                  child: CustomPaint(
                    painter: LabelPainter(layout, widget.content),
                  ),
                ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () async {
              final next = await editLabel(
                context,
                widget.content,
                [
                  if (widget.item != null)
                    labelTarget('item', 'This item', ['item:${widget.item}']),
                  if (widget.space != null)
                    labelTarget('space', 'Entire Space', [
                      'space:${widget.space}',
                    ]),
                ],
                active: library?.assigned(widget.item, widget.space)?['id'],
              );
              if (next != null && mounted) {
                setState(() {
                  library = next;
                  if (next.assignmentChanged || next.printTemplateId != null) {
                    savedId = next.printTemplateId;
                  }
                  failed = false;
                });
              }
            },
            child: Text(
              widget.item == null ? 'Label template maker' : 'Customize',
            ),
          ),
        ),
        if (savedId != null &&
            savedId == library?.assigned(widget.item, widget.space)?['id'])
          SavedLabelStatus(LabelStock.fromLayout(layout)),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: printing || library == null ? null : printCard,
            icon: const Icon(Icons.print),
            label: Text(widget.item == null ? 'Print bin label' : 'Print'),
          ),
        ),
        if (failed)
          TextButton(
            onPressed: load,
            child: const Text('Using standard preview. Retry template sync'),
          ),
      ],
    );
  }
}
