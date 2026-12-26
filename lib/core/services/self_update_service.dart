import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class UpdateCheckResult {
  final bool updateAvailable;
  final String? apkUrl;
  final String? latestVersion;
  final String? htmlUrl;

  const UpdateCheckResult({
    required this.updateAvailable,
    this.apkUrl,
    this.latestVersion,
    this.htmlUrl,
  });
}

class DownloadProgress {
  final int downloaded;
  final int total;

  const DownloadProgress(this.downloaded, this.total);

  double? get progress => total > 0 ? downloaded / total : null;
}

class NoReleaseException implements Exception {
  final String message;
  const NoReleaseException([this.message = 'Tidak ada release yang tersedia']);
  @override
  String toString() => message;
}

class DownloadCancelledException implements Exception {
  final String message;
  const DownloadCancelledException([this.message = 'Download dibatalkan']);
  @override
  String toString() => message;
}

class SelfUpdateService {
  static const _repoOwner = 'Zhseesh';
  static const _repoName = 'WeddingManagementFlutter';
  static const _updateDirName = 'update_cache';
  static const _cleanupFlagName = 'pending_apk_cleanup';

  Future<Directory> _getUpdateDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _updateDirName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _getCleanupFlag() async {
    final base = await getApplicationDocumentsDirectory();
    return File(p.join(base.path, _cleanupFlagName));
  }

  /// Cek update dari GitHub Releases.
  Future<UpdateCheckResult> checkForUpdate(String currentVersion) async {
    final response = await http.get(
      Uri.parse(
          'https://api.github.com/repos/$_repoOwner/$_repoName/releases/latest'),
      headers: {
        'Accept': 'application/vnd.github.v3+json',
        'User-Agent': 'Flutter-WeddingManagement-App',
      },
    );

    if (response.statusCode == 404) {
      throw const NoReleaseException();
    }

    if (response.statusCode != 200) {
      throw Exception('Server merespon dengan kode ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final tag = data['tag_name'].toString().replaceFirst(RegExp(r'^v'), '');
    final htmlUrl = data['html_url']?.toString();

    // Pilih asset APK sesuai ABI (utamakan arm64-v8a).
    String? apkUrl;
    final assets = data['assets'] as List<dynamic>? ?? [];
    final apks = assets.whereType<Map<String, dynamic>>().where((asset) {
      final name = asset['name']?.toString().toLowerCase() ?? '';
      return name.endsWith('.apk');
    }).toList();

    for (final abi in const ['arm64-v8a', 'armeabi-v7a', 'x86_64']) {
      for (final asset in apks) {
        final name = asset['name']?.toString().toLowerCase() ?? '';
        if (name.contains(abi)) {
          apkUrl = asset['browser_download_url']?.toString();
          break;
        }
      }
      if (apkUrl != null) break;
    }
    if (apkUrl == null && apks.isNotEmpty) {
      apkUrl = apks.first['browser_download_url']?.toString();
    }

    return UpdateCheckResult(
      updateAvailable: tag != currentVersion,
      apkUrl: apkUrl,
      latestVersion: tag,
      htmlUrl: htmlUrl,
    );
  }

  /// Download APK ke update_cache/ directory.
  /// Mengembalikan path file.
  Future<String> downloadApk(
    String url,
    void Function(DownloadProgress) onProgress, {
    Future<bool> Function()? onCancel,
  }) async {
    final dir = await _getUpdateDir();
    final fileName =
        'weddingmanagement_update_${DateTime.now().millisecondsSinceEpoch}.apk';
    final tmpPath = p.join(dir.path, '$fileName.tmp');
    final finalPath = p.join(dir.path, fileName);

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode != 200) {
        throw Exception('Download gagal: HTTP ${streamedResponse.statusCode}');
      }

      final contentLength = streamedResponse.contentLength ?? 0;
      final sink = File(tmpPath).openWrite();
      int downloaded = 0;

      try {
        await for (final chunk in streamedResponse.stream) {
          sink.add(chunk);
          downloaded += chunk.length;
          onProgress(DownloadProgress(downloaded, contentLength));

          if (onCancel != null && await onCancel()) {
            throw const DownloadCancelledException();
          }
        }
        await sink.flush();
        await sink.close();

        // Rename tmp → final
        await File(tmpPath).rename(finalPath);
      } catch (e) {
        await sink.close();
        if (await File(tmpPath).exists()) {
          await File(tmpPath).delete();
        }
        rethrow;
      }

      return finalPath;
    } finally {
      client.close();
    }
  }

  /// Buka APK dengan sistem installer Android.
  Future<bool> launchInstaller(String path) async {
    final result = await OpenFilex.open(path);

    if (result.type == ResultType.done) {
      // Tandai file untuk cleanup saat app dibuka kembali
      await _markForCleanup();
      return true;
    }

    return false;
  }

  /// Tandai file APK untuk dihapus saat app berikutnya dibuka.
  Future<void> _markForCleanup() async {
    final flag = await _getCleanupFlag();
    await flag.writeAsString(DateTime.now().toIso8601String());
  }

  /// Bersihkan file APK yang sudah dipakai untuk instalasi sebelumnya.
  /// Dipanggil di main() sebelum runApp().
  Future<void> cleanupApk() async {
    final flag = await _getCleanupFlag();
    if (!await flag.exists()) return;

    // Hapus semua file .apk dan .tmp di update_cache
    final dir = await _getUpdateDir();
    final files = dir.listSync();
    for (final f in files) {
      if (f is File && (f.path.endsWith('.apk') || f.path.endsWith('.tmp'))) {
        try {
          await f.delete();
        } catch (_) {
          // Ignore, file mungkin sedang dipakai
        }
      }
    }

    // Hapus flag
    try {
      await flag.delete();
    } catch (_) {
      // Ignore
    }
  }
}
