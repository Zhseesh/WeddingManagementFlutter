import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:weddingmanagementf/core/database/database_helper.dart';

class ParsedAttachment {
  final List<String> bases64;

  const ParsedAttachment({this.bases64 = const []});
}

class BackupPayload {
  final String? app;
  final int schemaVersion;
  final String? exportedAt;
  final Map<String, List<Map<String, dynamic>>> tables;
  final List<ParsedAttachment> attachments;
  final List<String> missingTables;

  const BackupPayload({
    required this.app,
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
    required this.attachments,
    required this.missingTables,
  });
}

class BackupService {
  final DatabaseHelper _dbHelper;
  BackupService(this._dbHelper);

  static const int schemaVersion = 2;
  static const int minSupportedSchemaVersion = 1;
  static const String appId = 'weddingmanagementf';

  static const List<String> tables = [
    'settings',
    'wedding_profiles',
    'guests', // BARU — child dari wedding_profiles
    'budgets',
    'budget_categories',
    'vendors',
    'transactions',
    'vendor_payments',
    'installments',
    'installment_schedules',
    'installment_payments',
    'engagement_items',
    'dowry_items',
    'checklists',
    'reminders',
    'attachments',
  ];

  static const List<String> _deleteOrder = [
    'installment_payments',
    'vendor_payments',
    'installment_schedules',
    'installments',
    'vendors',
    'transactions',
    'budget_categories',
    'budgets',
    'checklists',
    'engagement_items',
    'dowry_items',
    'reminders',
    'attachments',
    'guests', // BARU — harus dihapus sebelum wedding_profiles
    'wedding_profiles',
    'settings',
  ];

  Future<String> exportToJson() async {
    final db = await _dbHelper.database;
    final data = <String, dynamic>{};
    for (final t in tables) {
      final rows = await db.query(t);
      if (t == 'attachments') {
        for (final row in rows) {
          final list = <String>[];
          final path = row['file_path'] as String?;
          if (path != null && path.isNotEmpty) {
            try {
              final file = File(path);
              if (await file.exists()) {
                final bytes = await file.readAsBytes();
                final ext = file.path.split('.').last;
                list.add('${base64Encode(bytes)}|.$ext');
              }
            } catch (_) {}
          }
          row['attachment_bases64'] = list;
        }
      }
      data[t] = rows;
    }
    final out = {
      'schema_version': schemaVersion,
      'app': appId,
      'exported_at': DateTime.now().toIso8601String(),
      'data': data,
    };
    return const JsonEncoder.withIndent('  ').convert(out);
  }

  Future<File> writeBackupFile() async {
    final json = await exportToJson();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${dir.path}/backup_wedding_$stamp.json');
    await file.writeAsString(json);
    return file;
  }

  static BackupPayload parse(String raw) {
    dynamic parsed;
    try {
      parsed = jsonDecode(raw);
    } catch (_) {
      throw const FormatException('File bukan JSON yang valid.');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const FormatException('Format file tidak dikenali.');
    }
    final versionRaw = parsed['schema_version'];
    if (versionRaw is! num) {
      throw const FormatException('Versi skema tidak ada di file backup.');
    }
    final dataRaw = parsed['data'];
    if (dataRaw is! Map) {
      throw const FormatException(
          'File backup tidak memiliki bagian "data".');
    }
    final dataMap = Map<String, dynamic>.from(dataRaw);

    final tablesMap = <String, List<Map<String, dynamic>>>{};
    final missingTables = <String>[];
    for (final t in tables) {
      final rawRows = dataMap[t];
      if (rawRows is! List) {
        missingTables.add(t);
        tablesMap[t] = <Map<String, dynamic>>[];
        continue;
      }
      final rows = <Map<String, dynamic>>[];
      for (final e in rawRows) {
        if (e is! Map) {
          throw FormatException('Baris tabel "$t" tidak valid.');
        }
        rows.add(Map<String, dynamic>.from(e));
      }
      tablesMap[t] = rows;
    }

    final attachments = <ParsedAttachment>[];
    for (final row in tablesMap['attachments']!) {
      final bases64 = <String>[];
      if (row.containsKey('attachment_bases64')) {
        final rawList = row.remove('attachment_bases64');
        if (rawList is List) {
          for (final e in rawList) {
            if (e is String && e.isNotEmpty) bases64.add(e);
          }
        }
      } else if (row.containsKey('attachment_base64')) {
        final single = row.remove('attachment_base64');
        if (single is String && single.isNotEmpty) bases64.add(single);
      }
      attachments.add(ParsedAttachment(bases64: bases64));
    }

    return BackupPayload(
      app: parsed['app'] as String?,
      schemaVersion: versionRaw.toInt(),
      exportedAt: parsed['exported_at'] as String?,
      tables: tablesMap,
      attachments: attachments,
      missingTables: missingTables,
    );
  }

  String? validateJson(String raw) {
    final BackupPayload payload;
    try {
      payload = parse(raw);
    } on FormatException catch (e) {
      return e.message;
    } catch (_) {
      return 'File bukan JSON yang valid.';
    }
    return _validatePayload(payload);
  }

  String? _validatePayload(BackupPayload payload) {
    if (payload.app != appId) {
      return 'File bukan backup dari aplikasi ini.';
    }
    if (payload.schemaVersion < minSupportedSchemaVersion ||
        payload.schemaVersion > schemaVersion) {
      return 'Versi skema tidak didukung (file: ${payload.schemaVersion}, aplikasi: $schemaVersion).';
    }
    if (payload.missingTables.isNotEmpty) {
      return 'File backup kehilangan tabel "${payload.missingTables.first}".';
    }
    return null;
  }

  Future<void> importFromJson(String raw) async {
    final payload = parse(raw);
    final validationError = _validatePayload(payload);
    if (validationError != null) {
      throw FormatException(validationError);
    }

    final createdFiles = <String>[];
    try {
      final attachmentRows = payload.tables['attachments']!;
      for (var i = 0; i < attachmentRows.length; i++) {
        if (i >= payload.attachments.length) break;
        final bases64 = payload.attachments[i].bases64;
        if (bases64.isEmpty) continue;
        String? firstSavedPath;
        for (final data in bases64) {
          final savedPath = await _saveAttachmentFromBase64(data);
          if (savedPath != null) {
            createdFiles.add(savedPath);
            firstSavedPath ??= savedPath;
          }
        }
        if (firstSavedPath != null) {
          attachmentRows[i]['file_path'] = firstSavedPath;
        }
      }

      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        for (final t in _deleteOrder) {
          await txn.delete(t);
        }
        for (final t in tables) {
          final rows = payload.tables[t] ?? const <Map<String, dynamic>>[];
          for (final row in rows) {
            await txn.insert(t, row);
          }
        }
      });
    } catch (e) {
      for (final path in createdFiles) {
        try {
          await File(path).delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<String?> _saveAttachmentFromBase64(String data) async {
    final parts = data.split('|');
    if (parts.length != 2 || parts[0].isEmpty) return null;
    try {
      final bytes = base64Decode(parts[0]);
      final extension = parts[1];
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/attachments');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final filename =
          'att_imp_${DateTime.now().microsecondsSinceEpoch}$extension';
      final dest = File('${dir.path}/$filename');
      await dest.writeAsBytes(bytes);
      return dest.path;
    } catch (_) {
      return null;
    }
  }
}