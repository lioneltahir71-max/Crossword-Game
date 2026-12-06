import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Gallery saving goes through a small Kotlin MediaStore channel
/// (android/app/src/main/kotlin/.../MainActivity.kt) → Pictures/Who Asked That/.
class NativeService {
  static const _ch = MethodChannel('who_asked_that/gallery');

  /// Returns the saved content URI / path. Throws on failure — callers must
  /// only show "IMAGE SAVED!" after this completes successfully.
  static Future<String> saveToGallery(Uint8List png, String fileName) async {
    final res = await _ch.invokeMethod<String>('saveImage', {'bytes': png, 'name': fileName});
    if (res == null || res.isEmpty) throw PlatformException(code: 'SAVE_FAILED', message: 'No file was written');
    return res;
  }

  /// Writes PNGs to the cache dir and opens the Android share sheet.
  static Future<void> sharePngs(Map<String, Uint8List> files, {String? text}) async {
    final dir = await getTemporaryDirectory();
    final xfiles = <XFile>[];
    for (final e in files.entries) {
      final f = File('${dir.path}/${e.key}');
      await f.writeAsBytes(e.value, flush: true);
      xfiles.add(XFile(f.path, mimeType: 'image/png', name: e.key));
    }
    await Share.shareXFiles(xfiles, text: text);
  }

  static Future<bool> openUrl(String url) async {
    final uri = Uri.parse(url);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Opens X with the tweet pre-filled. Images must be attached by the user
  /// (X intents cannot attach media) — the app never posts on its own.
  static Future<bool> openXCompose(String text) =>
      openUrl('https://x.com/intent/post?text=${Uri.encodeComponent(text)}');

  static Future<void> copy(String text) => Clipboard.setData(ClipboardData(text: text));
}
