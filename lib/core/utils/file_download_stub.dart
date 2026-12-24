/// The last file a test asked to download.
List<int>? debugLastDownloadBytes;

/// Non-web fallback stub for downloading files
void downloadFileBytes({
  required List<int> bytes,
  required String fileName,
  String mimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
}) {
  // Stub for non-web environments (e.g. Flutter VM / unit tests)
  debugLastDownloadBytes = bytes;
}
