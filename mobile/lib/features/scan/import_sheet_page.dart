import '../../core/spreadsheet_file.dart';
import '../../core/app_theme.dart';
import 'dart:io';
import 'dart:typed_data';
import 'spreadsheet_destination_sheet.dart';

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
    this.pickOnOpen = false,
  });

  final ApiClient api;
  final String location;
  final String? shareId;
  final String? spaceId;
  final String kind;
  final String? initialFilePath;
  final String? initialFilename;
  final bool pickOnOpen;

  @override
  State<ImportSheetPage> createState() => _ImportSheetPageState();
}

class _ImportSheetPageState extends State<ImportSheetPage> {
  _ImportState _state = _ImportState.ready;
  String? _filename;
  String? _errorMessage;
  Map<String, dynamic>? _pendingImport;

  ImportDestination? _destination;
  PlatformFile? _file;
  bool _choosing = false;
  @override
  void initState() {
    super.initState();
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
        type: FileType.any,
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
      if (widget.pickOnOpen && _file == null) Navigator.pop(context, false);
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

    if (widget.kind == 'inventory' && _destination == null) {
      _choosing = true;
      setState(() => _state = _ImportState.choosingDestination);
      try {
        final destination = await showModalBottomSheet<ImportDestination>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          isDismissible: false,
          enableDrag: false,
          showDragHandle: false,
          builder: (_) => SpreadsheetDestinationSheet(
            api: widget.api,
            filename: file.name,
            location: widget.location,
            spaceId: widget.spaceId,
            shareId: widget.shareId,
          ),
        );
        if (!mounted) return;
        if (destination == null) {
          Navigator.pop(context, false);
          return;
        }
        _destination = destination;
      } finally {
        _choosing = false;
      }
    }
    setState(() {
      _file = file;
      _filename = widget.kind == 'inventory'
          ? spreadsheetDisplayName(file.name)
          : file.name;
      _errorMessage = null;
      _state = _ImportState.uploading;
    });

    try {
      final api = _destination?.api ?? widget.api;
      api.assertCurrentContext();
      if (file.path == null && file.bytes == null && file.readStream != null) {
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in file.readStream!) {
          bytes.add(chunk);
        }
        file = PlatformFile(
          name: file.name,
          size: file.size,
          bytes: bytes.takeBytes(),
        );
        _file = file;
      }
      final multipart = await _multipartFile(file);
      final source = await api.uploadConnectorSource(
        file: multipart,
        location: _destination?.name ?? widget.location,
        shareId: widget.shareId,
        kind: widget.kind,
        spaceId: _destination?.id ?? widget.spaceId,
        direct: widget.kind == 'inventory',
      );
      if (!mounted) return;
      if (widget.kind == 'inventory') {
        _pendingImport = source;
        await _finishImport();
        return;
      }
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

  Future<void> _finishImport() async {
    final source = _pendingImport;
    if (source == null) return;
    setState(() {
      _state = _ImportState.uploading;
      _errorMessage = null;
    });
    try {
      Map<String, dynamic> receipt;
      var batches = 0;
      do {
        receipt = await (_destination?.api ?? widget.api).connectorImport(
          source['id'] as String,
          action: 'import',
          data: {},
        );
        if (++batches > 30) {
          throw const FormatException(
            'Import is still pending. Resume to check saved results.',
          );
        }
      } while (receipt['status'] == 'importing');
      final counts = receipt['counts'] as Map;
      if (counts['failed'] != 0 ||
          counts['pending'] != 0 ||
          counts['skipped'] != 0) {
        throw FormatException(
          '${counts['imported']} items saved; ${counts['failed']} could not be saved. Resume to retry only unfinished rows.',
        );
      }
      if (receipt['status'] != 'complete') {
        throw const FormatException(
          'The save could not be confirmed. Resume the import.',
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "${counts['imported']} items saved to ${_destination?.name ?? widget.location}.",
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = describeError(error).$1;
          _state = _ImportState.ready;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _state != _ImportState.uploading,
      child: Scaffold(
        backgroundColor: AppTheme.adaptive(context, Colors.black),
        appBar: AppBar(
          title: AppText(
            widget.kind == 'bom' ? 'Import parts list' : 'Import spreadsheet',
          ),
          centerTitle: true,
          backgroundColor: AppTheme.adaptive(context, Colors.black),
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: _state != _ImportState.uploading,
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_state) {
              _ImportState.choosingDestination => const SizedBox.shrink(),
              _ImportState.ready => _ReadyView(
                key: const ValueKey('ready'),
                location: _destination?.name ?? widget.location,
                errorMessage: _errorMessage,
                onChooseFile: _pendingImport == null
                    ? (_destination != null && _file != null
                          ? () => _importFile(_file!)
                          : _pickAndImport)
                    : _finishImport,
                resuming: _pendingImport != null || _destination != null,
              ),
              _ImportState.uploading => _UploadingView(
                key: const ValueKey('uploading'),
                filename: _filename ?? 'Spreadsheet',
                location: _destination?.name ?? widget.location,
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
    required this.location,
    required this.errorMessage,
    required this.onChooseFile,
    this.resuming = false,
  });

  final String location;
  final String? errorMessage;
  final VoidCallback onChooseFile;
  final bool resuming;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      children: [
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
              fontWeight: FontWeight.w400,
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
            child: AppText(resuming ? 'Resume import' : 'Choose file'),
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
                fontWeight: FontWeight.w400,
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
