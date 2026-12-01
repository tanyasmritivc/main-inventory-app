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
    return record(assignments['item:$item'] ?? assignments['space:$space']);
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
  Map<String, double>? previewArea,
}) => Navigator.push<LabelLibrary>(
  context,
  MaterialPageRoute(
    builder: (_) => _Designer(content, targets, active, samples, previewArea),
  ),
);

class _Designer extends StatefulWidget {
  const _Designer(
    this.content,
    this.targets,
    this.active,
    this.samples,
    this.previewArea,
  );
  final List<LabelContent> samples;
  final Map<String, double>? previewArea;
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
        'previewArea': widget.previewArea,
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
      :root{color-scheme:light;--ld-surface:#fff;--ld-panel:#fafafa;--ld-input:#f2f2f3;--ld-well:#f5f5f6;--ld-line:#dedee1;--ld-edge:#94949b;--ld-text:#171719;--ld-secondary:#52525b;--ld-quiet:#65656e;--ld-delete:#b42324}
      :root.dark{color-scheme:dark;--ld-surface:#18181a;--ld-panel:#141416;--ld-input:#222225;--ld-well:#111113;--ld-line:#2a2a2d;--ld-edge:#6e6e75;--ld-text:#f7f5f1;--ld-secondary:#a8a8ae;--ld-quiet:#8c8c93;--ld-delete:#ff6b6b}</style></head><body><main></main><template id="icons">$icons</template><script type="module">
      $code
      const setup=JSON.parse(new TextDecoder().decode(Uint8Array.from(atob("$encoded"),c=>c.charCodeAt(0))));
      let previewToken=0;
      const pending=new Map();
      window.resolvePreview=(token,sample)=>{pending.get(token)?.(sample);pending.delete(token);};
      setup.sampleAt=index=>new Promise(resolve=>{
        const token=++previewToken;pending.set(token,resolve);
        LabelPreview.postMessage(JSON.stringify([token,index]));
      });
      setup.onUseForPrinting=id=>LabelPrint.postMessage(id);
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
        await sender.runJavaScript(
          'window.labelReply(${jsonEncode(library!.data)},null)',
        );
      }
    } catch (_) {
      if (mounted) {
        await sender.runJavaScript(
          "window.labelReply(null,'Could not sync changes. Reopen the designer to load the latest version.')",
        );
      }
    } finally {
      if (mounted) setState(() => writing = false);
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
  LabelPainter(this.layout, this.content);
  final LabelMap layout;
  final LabelContent content;
  @override
  void paint(Canvas canvas, Size size) {
    final h = (layout['height'] as num).toDouble();
    canvas.save();
    canvas.scale(size.width / 400, size.height / h);
    canvas.clipRect(Rect.fromLTWH(0, 0, 400, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, 400, h), Paint()..color = Colors.white);
    final ink = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (final field in layout['fields'] as List) {
      final f = field as Map,
          kind = f['kind'],
          sz = (f['size'] as num).toDouble();
      final storedWidth = f['width'];
      final fixedWidth = storedWidth is num && storedWidth.isFinite
          ? storedWidth.clamp(20, 400).toDouble()
          : null;
      final x = ((f['x'] as num) * 400)
          .clamp(0, 400 - (kind == 'qr' ? sz : fixedWidth ?? 20))
          .toDouble();
      final y = ((f['y'] as num) * h)
          .clamp(0, h - (kind == 'qr' ? sz : sz * 1.25))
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

  @override
  bool shouldRepaint(LabelPainter old) =>
      layout != old.layout || content != old.content;
}

Map<String, double>? labelPreviewArea(Map<String, Object>? paper) {
  final width = paper?['width_mm'], height = paper?['height_mm'];
  if (width is! num || height is! num || paper?['paper'] == 'sheet') {
    return null;
  }
  if (paper?['margins'] case final List<num> m when m.length == 4) {
    return {
      'width': width - m[1].toDouble() - m[3],
      'height': height - m[0].toDouble() - m[2],
    };
  }
  final inset = math.min(2.0, math.min(width, height) * .04);
  return {
    'width': width.toDouble() - 2 * inset,
    'height': height.toDouble() - 2 * inset,
  };
}

PdfPageFormat labelPageFormat(PaperSettings paper, {PdfPageFormat? fallback}) {
  if (paper['sheet_size'] == 'a4') return PdfPageFormat.a4;
  if (paper['sheet_size'] == 'letter') return PdfPageFormat.letter;
  if (paper['paper'] == 'label') {
    return PdfPageFormat(
      (paper['width_mm'] as num) * PdfPageFormat.mm,
      (paper['height_mm'] as num) * PdfPageFormat.mm,
    );
  }
  return fallback ?? PdfPageFormat.letter;
}

Future<Uint8List> renderLabelPng(LabelMap layout, LabelContent content) async {
  final h = (layout['height'] as num).toDouble(), rec = ui.PictureRecorder();
  final scale = math.min(3.0, 2400 / h);
  LabelPainter(
    layout,
    content,
  ).paint(Canvas(rec), Size(400 * scale, h * scale));
  final picture = rec.endRecording(),
      image = await picture.toImage((400 * scale).ceil(), (h * scale).ceil());
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}

Future<Uint8List> labelDocument(
  List<(LabelMap, LabelContent)> rows,
  Map<String, Object> paper, {
  PdfPageFormat? sheet,
}) async {
  final document = pw.Document();
  final isSheet = paper['paper'] == 'sheet';
  final page = labelPageFormat(paper, fallback: sheet);
  final inset = isSheet
      ? math.max(
          10.0,
          math.max(
            math.max(page.marginLeft, page.marginRight),
            math.max(page.marginTop, page.marginBottom),
          ),
        )
      : math.min(2 * PdfPageFormat.mm, math.min(page.width, page.height) * .04);
  final margins = paper['margins'] as List<num>?;
  final padding = margins == null
      ? pw.EdgeInsets.all(inset)
      : pw.EdgeInsets.fromLTRB(
          margins[3] * PdfPageFormat.mm,
          margins[0] * PdfPageFormat.mm,
          margins[1] * PdfPageFormat.mm,
          margins[2] * PdfPageFormat.mm,
        );
  final width = page.width - padding.left - padding.right,
      height = page.height - padding.top - padding.bottom;
  final columns = isSheet ? math.max(1, (width / 180).floor()) : 1,
      bands = isSheet ? math.max(1, (height / 100).floor()) : 1;
  final slots = columns * bands;
  for (int i = 0; i < rows.length; i += slots) {
    final cells = <pw.Widget>[];
    for (final (layout, content) in rows.skip(i).take(slots)) {
      final fitted = paper['profile_id'] == null
          ? layout
          : <String, dynamic>{
              ...layout,
              'height': (400 * height / width).clamp(1, 8000),
            };
      final data = pw.MemoryImage(await renderLabelPng(fitted, content));
      cells.add(
        pw.Image(
          data,
          fit: pw.BoxFit.contain,
          width: width / columns,
          height: height / bands,
        ),
      );
    }
    document.addPage(
      pw.Page(
        pageFormat: page,
        margin: padding,
        build: (_) => pw.Column(
          children: [
            for (int j = 0; j < cells.length; j += columns)
              pw.Row(children: cells.skip(j).take(columns).toList()),
          ],
        ),
      ),
    );
  }
  return document.save();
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
  State<EditableLabelCard> createState() => _EditableLabelCardState();
}

class _EditableLabelCardState extends State<EditableLabelCard> {
  LabelLibrary? library;
  bool failed = false, printing = false;
  String? jobLayout;
  PaperSettings? paper;
  LabelMap? get layout =>
      library?.record(jobLayout)?['layout'] as LabelMap? ??
      library?.layout(widget.item, widget.space);

  Future<void> printCard() async {
    if (printing || library == null) return;
    final chosen = await chooseLabelPaper(
      context,
      layoutHeight: (layout?['height'] as num? ?? 200).toDouble(),
      previous: paper,
    );
    if (!mounted || chosen == null) return;
    setState(() {
      printing = true;
      paper = chosen;
    });
    try {
      final design = layout;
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
      if (Platform.isIOS && chosen['paper'] != 'auto') {
        final result = await const MethodChannel('com.findez.app/item-labels')
            .invokeMethod('print', {
              ...chosen,
              'space': name,
              'bin_image': png,
              if (design != null)
                'document': await labelDocument([
                  (design, widget.content),
                ], chosen),
            });
        if (result != null) await rememberLabelStock(chosen);
      } else {
        final completed = await Printing.layoutPdf(
          name: name,
          format: labelPageFormat(chosen),
          onLayout: (page) async {
            if (design != null) {
              return labelDocument(
                [(design, widget.content)],
                chosen,
                sheet: page,
              );
            }
            final pdf = pw.Document();
            pdf.addPage(
              pw.Page(
                pageFormat: labelPageFormat(chosen, fallback: page),
                margin: const pw.EdgeInsets.all(3),
                build: (_) => pw.Center(
                  child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain),
                ),
              ),
            );
            return pdf.save();
          },
        );
        if (completed) await rememberLabelStock(chosen);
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
                  aspectRatio: 400 / (layout['height'] as num),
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
                active:
                    jobLayout ??
                    library?.assigned(widget.item, widget.space)?['id'],
                previewArea: labelPreviewArea(paper),
              );
              if (next != null && mounted) {
                setState(() {
                  library = next;
                  if (next.assignmentChanged || next.printTemplateId != null) {
                    jobLayout = next.printTemplateId;
                  }
                  failed = false;
                });
                if (next.printTemplateId != null) await printCard();
              }
            },
            child: const Text('Label template maker'),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: printing || library == null ? null : printCard,
            icon: const Icon(Icons.print),
            label: Text(
              widget.item == null ? 'Print bin label' : 'Print / PDF',
            ),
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
