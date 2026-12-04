const spreadsheetExtensions = ['xlsx', 'csv', 'json'];
const spreadsheetByteLimit = 10 * 1024 * 1024;
const spreadsheetFormats = 'Excel (.xlsx), CSV, or JSON, up to 10 MB';

bool isSpreadsheetFilename(String name) =>
    name.contains('.') &&
    spreadsheetExtensions.contains(name.split('.').last.toLowerCase());

/// iOS file providers can prepend one or more transfer IDs to the original name.
String spreadsheetDisplayName(String filename) {
  final base = filename.split(RegExp(r'[/\\]')).last.trim();
  final dot = base.lastIndexOf('.');
  final extension = dot < 0 ? '' : base.substring(dot);
  final stem = dot < 0 ? base : base.substring(0, dot);
  final cleaned = stem
      .replaceFirst(
        RegExp(
          r'^(?:(?:[0-9a-f]{32}|[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})(?:[_ ]+|$))+',
          caseSensitive: false,
        ),
        '',
      )
      .trim();
  return '${cleaned.isEmpty ? 'Spreadsheet' : cleaned}$extension';
}
