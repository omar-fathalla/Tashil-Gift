import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'file_download_helper.dart';

enum ReceiptImageStatus {
  ok,

  /// The server says the file is gone (403 and 404 both mean that for a
  /// download link), so opening the link only shows an error page.
  missing,

  /// No answer (network, timeout, server error): the file may be there.
  unavailable,
}

class ReceiptImageFetch {
  final ReceiptImageStatus status;
  final List<int> bytes;
  final String extension;

  const ReceiptImageFetch(
    this.status, {
    this.bytes = const [],
    this.extension = 'jpg',
  });

  String get mimeType =>
      extension == 'jpg' ? 'image/jpeg' : 'image/$extension';
}

String _extensionFrom(String type, [String path = '']) {
  for (final ext in const ['png', 'webp']) {
    if (type.toLowerCase().contains(ext)) return ext;
  }
  for (final ext in const ['png', 'webp']) {
    if (path.toLowerCase().endsWith('.$ext')) return ext;
  }
  return 'jpg';
}

/// Reads a receipt image from its stored link (or embedded `data:` image).
Future<ReceiptImageFetch> fetchReceiptImage(
  String url, {
  http.Client? client,
  Duration timeout = const Duration(seconds: 30),
}) async {
  const unavailable = ReceiptImageFetch(ReceiptImageStatus.unavailable);
  if (url.startsWith('data:image')) {
    try {
      final comma = url.indexOf(',');
      return ReceiptImageFetch(
        ReceiptImageStatus.ok,
        bytes: base64Decode(url.substring(comma + 1)),
        extension: _extensionFrom(url.substring(0, comma)),
      );
    } catch (_) {
      return const ReceiptImageFetch(ReceiptImageStatus.missing);
    }
  }
  if (!url.startsWith('http')) {
    return const ReceiptImageFetch(ReceiptImageStatus.missing);
  }
  final httpClient = client ?? http.Client();
  try {
    final uri = Uri.parse(url);
    final response = await httpClient.get(uri).timeout(timeout);
    if (response.statusCode == 403 || response.statusCode == 404) {
      return const ReceiptImageFetch(ReceiptImageStatus.missing);
    }
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
      return unavailable;
    }
    return ReceiptImageFetch(
      ReceiptImageStatus.ok,
      bytes: response.bodyBytes,
      extension: _extensionFrom(
        response.headers['content-type'] ?? '',
        uri.path,
      ),
    );
  } catch (_) {
    return unavailable;
  } finally {
    if (client == null) httpClient.close();
  }
}

/// Downloads a receipt image and tells the user how it went. A missing file
/// gets a message instead of a browser tab with an error page (TAG-206).
Future<ReceiptImageStatus> downloadReceiptImage(
  BuildContext context, {
  required String url,
  required String receiptNumber,
  required bool isAr,
  String partSuffix = '',
  http.Client? client,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final cs = Theme.of(context).colorScheme;

  void show(String text, IconData icon, Color background, Color foreground) {
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(icon, color: foreground, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  final image = await fetchReceiptImage(url, client: client);
  switch (image.status) {
    case ReceiptImageStatus.ok:
      final number = receiptNumber.trim();
      final name = number.isNotEmpty
          ? number.replaceAll(RegExp(r'[^\w\-]'), '_')
          : 'receipt_${DateTime.now().millisecondsSinceEpoch}';
      final fileName = '$name$partSuffix.${image.extension}';
      downloadFileBytes(
        bytes: image.bytes,
        fileName: fileName,
        mimeType: image.mimeType,
      );
      show(
        isAr
            ? 'تم تحميل الفاتورة بنجاح: $fileName'
            : 'Invoice downloaded successfully: $fileName',
        Icons.check_circle_rounded,
        cs.primary,
        cs.onPrimary,
      );
    case ReceiptImageStatus.missing:
      show(
        isAr
            ? 'صورة الفاتورة مش موجودة على السيرفر'
            : 'The receipt image is not on the server',
        Icons.image_not_supported_rounded,
        cs.error,
        cs.onError,
      );
    case ReceiptImageStatus.unavailable:
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      ).catchError((_) => false);
      show(
        opened
            ? (isAr
                  ? 'تم فتح صورة الفاتورة في نافذة جديدة لحفظها'
                  : 'Receipt opened in a new tab to save')
            : (isAr
                  ? 'تعذر تحميل الفاتورة، يرجى المحاولة مرة أخرى'
                  : 'Failed to download receipt, please try again'),
        opened ? Icons.open_in_new_rounded : Icons.error_outline_rounded,
        opened ? cs.secondary : cs.error,
        opened ? cs.onSecondary : cs.onError,
      );
  }
  return image.status;
}
