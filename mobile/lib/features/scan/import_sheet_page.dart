import '../../core/spreadsheet_receipt.dart';
import '../../core/ui/utility_page.dart';
import '../../core/spreadsheet_file.dart';
import '../../core/app_theme.dart';
import 'dart:io';
import 'dart:typed_data';
import '../../core/upgrade_sheet.dart';
import 'spreadsheet_destination_sheet.dart';
import '../../core/ui/native_presentation.dart';

import 'package:dio/dio.dart' as dio;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'connector_review_page.dart';
import '../../core/api_error.dart';
import 'package:mobile/core/ui/app_text.dart';

enum _ImportState { ready, choosingDestination, uploading }

class ImportSheetPage extends StatefulWidget {
  const ImportSheetPage({
    super.key,
    required this.api,
    this.location = '',
    this.shareId,
    this.spaceId,
    this.kind = 'inventory',
    this.initialFilePath,
    this.initialFilename,
    this.initialBytes,
    this.pickOnOpen = false,
    this.onImported,
  }) : assert(initialBytes == null || initialFilename != null);

  Route<bool> route() => PageRouteBuilder<bool>(
    opaque: false,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => this,
  );

  final ApiClient api;
  final String location;
  final String? shareId;
  final String? spaceId;
  final String kind;
  final String? initialFilePath;
  final String? initialFilename;
  final Uint8List? initialBytes;
  final bool pickOnOpen;
  final ValueChanged<SpreadsheetReceipt>? onImported;

  @override
  State<ImportSheetPage> createState() => _ImportSheetPageState();
}

class _ImportSheetPageState extends State<ImportSheetPage> {
  _ImportState _state = _ImportState.ready;
  String? _filename;
  String? _errorMessage;

  String? _targetName;
  bool _choosing = false;
  @override
  void initState() {
    super.initState();
    final bytes = widget.initialBytes;
    if (bytes != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _importFile(
            PlatformFile(
              name: widget.initialFilename!,
              bytes: bytes,
              size: bytes.length,
            ),
          );
        }
      });
      return;
    }
    final path = widget.initialFilePath;
    if (path == null || path.isEmpty) {
      if (widget.pickOnOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _pickAndImport();
        });
      }
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _importSharedFile(path);
    });
  }

  Future<void> _importSharedFile(String path) async {
    try {
      final source = File(path);
      final size = await source.length();
      if (!mounted) return;
      await _importFile(
        PlatformFile(
          name: widget.initialFilename ?? source.uri.pathSegments.last,
          path: path,
          size: size,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'The shared spreadsheet could not be opened.';
        _state = _ImportState.ready;
      });
      debugPrint('[Import] shared file failed: $error');
    }
  }

  Future<dio.MultipartFile> _multipartFile(PlatformFile file) async {
    final safeName = file.name.replaceAll('/', '_').replaceAll('\\', '_');
    final path = file.path;
    if (path != null && path.isNotEmpty) {
      return dio.MultipartFile.fromFile(path, filename: safeName);
    }

    if (file.bytes != null) {
      return dio.MultipartFile.fromBytes(file.bytes!, filename: safeName);
    }
    final stream = file.readStream;
    if (stream == null) {
      throw StateError('The selected file could not be opened.');
    }
    return dio.MultipartFile.fromStream(
      () => stream,
      file.size,
      filename: safeName,
    );
  }

  Future<void> _pickAndImport() async {
    if (_choosing || _state == _ImportState.uploading) return;
    FilePickerResult? picked;
    try {
      _choosing = true;
      picked = await FilePicker.platform.pickFiles(
        type: widget.kind == 'inventory' ? FileType.custom : FileType.any,
        allowedExtensions: widget.kind == 'inventory'
            ? spreadsheetExtensions
            : null,
        allowMultiple: false,
        withData: false,
        withReadStream: true,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'The file picker could not open. Please try again.';
      });
      debugPrint('[Import] file picker failed: $error');
      return;
    } finally {
      _choosing = false;
    }
    if (!mounted) return;
    if (picked == null || picked.files.isEmpty) {
      if (widget.pickOnOpen) Navigator.pop(context, false);
      return;
    }

    await _importFile(picked.files.single);
  }

  Future<void> _importFile(PlatformFile file) async {
    if (!isSpreadsheetFilename(file.name)) {
      setState(() {
        _errorMessage = 'Choose an Excel (.xlsx), CSV, or JSON file.';
      });
      return;
    }
    if (file.size <= 0) {
      setState(() => _errorMessage = 'The selected file is empty.');
      return;
    }
    if (file.size > spreadsheetByteLimit) {
      setState(() {
        _errorMessage = 'Choose a spreadsheet smaller than 10 MB.';
      });
      return;
    }

    if (widget.kind == 'inventory') {
      await _importInventory(file);
      return;
    }
    setState(() {
      _filename = file.name;
      _errorMessage = null;
      _state = _ImportState.uploading;
    });
    try {
      final source = await widget.api.uploadConnectorSource(
        file: await _multipartFile(file),
        location: widget.location,
        kind: widget.kind,
        shareId: widget.shareId,
        spaceId: widget.spaceId,
      );
      if (!mounted) return;
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ConnectorReviewPage(api: widget.api, source: source),
        ),
      );
      if (!mounted) return;
      if (result == true) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _state = _ImportState.ready);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = describeError(error).$1;
        _state = _ImportState.ready;
      });
    }
  }

  Future<void> _importInventory(PlatformFile file) async {
    setState(() => _state = _ImportState.choosingDestination);
    final sheet = SpreadsheetDestinationSheet(
      api: widget.api,
      filename: file.name,
      location: widget.location,
      spaceId: widget.spaceId,
      shareId: widget.shareId,
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    final ImportDestination? selection;
    try {
      selection = usesNativePresentation
          ? await sheet.showNative(context)
          : await (reduce
                ? showGeneralDialog<ImportDestination>(
                    context: context,
                    barrierDismissible: true,
                    barrierColor: Colors.black.withAlpha(102),
                    barrierLabel: MaterialLocalizations.of(
                      context,
                    ).modalBarrierDismissLabel,
                    transitionDuration: const Duration(milliseconds: 140),
                    pageBuilder: (ctx, _, _) => Align(
                      alignment: Alignment.bottomCenter,
                      child: GestureDetector(
                        onVerticalDragEnd: (event) {
                          if ((event.primaryVelocity ?? 0) > 250) {
                            Navigator.pop(ctx);
                          }
                        },
                        child: sheet,
                      ),
                    ),
                  )
                : showModalBottomSheet<ImportDestination>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    barrierColor: Colors.black.withAlpha(102),
                    elevation: 0,
                    showDragHandle: false,
                    sheetAnimationStyle: const AnimationStyle(
                      duration: Duration(milliseconds: 420),
                      reverseDuration: Duration(milliseconds: 220),
                    ),
                    builder: (_) => sheet,
                  ));
    } catch (_) {
      if (mounted) {
        setState(() {
          _state = _ImportState.ready;
          _errorMessage = 'Could not open the space picker. Try again.';
        });
      }
      return;
    }
    if (!mounted) return;
    final destination = selection;
    if (destination == null) {
      Navigator.pop(context, false);
      return;
    }
    setState(() {
      _targetName = destination.name;
      _state = _ImportState.uploading;
    });
    var changed = false;
    try {
      final multipart = await _multipartFile(file);
      final target = await destination.resolve();
      changed = destination.space == null;
      target.api.assertCurrentContext();
      final result = await target.api.importSpreadsheet(
        file: multipart,
        location: target.name,
        shareId: widget.shareId,
      );
      target.api.assertCurrentContext();
      changed = changed || result.inserted > 0;
      if (result.failures > 0) throw const FormatException();
      if (!mounted) return;
      final count = result.inserted;
      widget.onImported?.call(
        SpreadsheetReceipt(
          count: count,
          space: target.name,
          spaceId: target.spaceId,
          inventoryId: target.api.inventoryContext?.inventoryId,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      if (widget.onImported == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: AppText(
              count == 0
                  ? 'Imported into ${target.name}'
                  : 'Imported $count ${count == 1 ? "item" : "items"} into ${target.name}',
            ),
          ),
        );
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _state = _ImportState.ready);
      final (reason, kind) = describeError(error);
      if (kind == ErrorKind.planLimit) {
        await showUpgradeSheet(context, widget.api, reason: reason);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              "Couldn't import that file. Try again or use a different file.",
            ),
          ),
        );
      }
      if (mounted) Navigator.pop(context, changed);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == 'inventory' &&
        (_state != _ImportState.ready ||
            (widget.pickOnOpen && _errorMessage == null) ||
            ((widget.initialFilePath != null || widget.initialBytes != null) &&
                _errorMessage == null))) {
      final busy = _state == _ImportState.uploading;
      return PopScope(
        canPop: !busy,
        child: Material(
          type: MaterialType.transparency,
          child: ColoredBox(
            color: busy ? Colors.black.withAlpha(219) : Colors.transparent,
            child: busy
                ? Center(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                          const SizedBox(height: 14),
                          AppText(
                            'Importing into $_targetName',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              color: Color(0xffa1a1a1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
    }
    return PopScope(
      canPop: _state != _ImportState.uploading,
      child: UtilityPage(
        title: widget.kind == 'bom'
            ? 'Import parts list'
            : 'Import spreadsheet',
        showBackButton: _state != _ImportState.uploading,
        body: SafeArea(
          top: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_state) {
              _ImportState.choosingDestination => const SizedBox.shrink(),
              _ImportState.ready => _ReadyView(
                key: const ValueKey('ready'),
                title: widget.kind == 'bom'
                    ? 'Import parts list'
                    : 'Import spreadsheet',
                location: widget.location,
                errorMessage: _errorMessage,
                onChooseFile: _pickAndImport,
              ),
              _ImportState.uploading => _UploadingView(
                key: const ValueKey('uploading'),
                filename: _filename ?? 'Spreadsheet',
                location: widget.location,
                direct: widget.kind == 'inventory',
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _ReadyView extends StatelessWidget {
  const _ReadyView({
    super.key,
    required this.title,
    required this.location,
    required this.errorMessage,
    required this.onChooseFile,
  });

  final String title;
  final String location;
  final String? errorMessage;
  final VoidCallback onChooseFile;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        UtilityHeading(title),
        if (location.isNotEmpty)
          AppText(
            'Save to',
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: 13,
            ),
          ),
        const SizedBox(height: 8),
        if (location.isNotEmpty)
          AppText(
            location,
            style: TextStyle(
              color: AppTheme.textPrimary(context),
              fontSize: 24,
              fontWeight: AppTypography.weight,
            ),
          ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onChooseFile,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const AppText('Choose file'),
          ),
        ),
        const SizedBox(height: 12),
        AppText(
          spreadsheetFormats,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textSecondary(context),
            fontSize: 13,
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 20),
          AppText(
            errorMessage!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 14,
            ),
          ),
        ],
      ],
    );
  }
}

class _UploadingView extends StatelessWidget {
  const _UploadingView({
    super.key,
    required this.filename,
    required this.location,
    required this.direct,
  });

  final String filename;
  final String location;
  final bool direct;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                color: AppTheme.adaptive(context, Colors.white),
                strokeWidth: 2.5,
              ),
            ),
            const SizedBox(height: 24),
            AppText(
              direct ? 'Saving items…' : 'Reading your file...',
              style: TextStyle(
                color: AppTheme.foreground(context, Colors.white),
                fontSize: 18,
                fontWeight: AppTypography.weight,
              ),
            ),
            const SizedBox(height: 8),
            AppText(
              direct
                  ? '$filename\nSaving to $location'
                  : '$filename\nPreparing a preview for $location',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            if (!direct)
              AppText(
                'You will review the rows before anything is saved.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
