import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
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

  const BackupPayload({
    required this.app,
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
    required this.attachments,
  });
}

/// Backup/restore JSON untuk seluruh database.
///
/// Format file:
/// ```json
/// {
///   "schema_version": 2,
///   "app": "weddingmanagementf",
///   "exported_at": "...",
///   "data": { "<nama_tabel>": [ { ...baris... } ] }
/// }
/// ```
///
/// Parser tidak menolak versi skema tertentu. File dari versi lama tetap bisa
/// diimpor: tabel yang belum ada dianggap kosong, kolom yang belum ada diisi
/// default, dan kolom asing dari versi lebih baru diabaikan. Tabel baru yang
/// belum dikenal aplikasi lama juga tetap dibaca selama tabel itu ada di
/// database saat ini.
class BackupService {
  final DatabaseHelper _dbHelper;
  BackupService(this._dbHelper);

  static const int schemaVersion = 2;
  static const String appId = 'weddingmanagementf';

  /// Urutan tabel yang dikenal, dipakai untuk urutan insert (parent dulu) dan
  /// delete (child dulu). Tabel lain di luar daftar ini ikut diekspor/diimpor
  /// secara otomatis, diurutkan alfabetis setelah tabel yang dikenal.
  static const List<String> _tableOrder = [
    'settings',
    'wedding_profiles',
    'guests',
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
    'guests',
    'wedding_profiles',
    'settings',
  ];

  Future<String> exportToJson() async {
    final db = await _dbHelper.database;
    final dbTables = await _discoverTables(db);
    final ordered = _orderTables(dbTables);
    final data = <String, dynamic>{};
    for (final t in ordered) {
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

  /// Baca JSON dari backup versi mana pun.
  ///
  /// Hanya JSON yang benar-benar tidak valid yang melempar [FormatException].
  /// Field yang belum ada di file lama diisi default (schema_version = 1,
  /// app = null, data = kosong). Penolakan versi/aplikasi dilakukan di
  /// [validateJson].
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
    final version = versionRaw is num ? versionRaw.toInt() : 1;

    final dataRaw = parsed['data'];
    final dataMap = dataRaw is Map
        ? Map<String, dynamic>.from(dataRaw)
        : const <String, dynamic>{};

    final tables = <String, List<Map<String, dynamic>>>{};
    for (final entry in dataMap.entries) {
      final rawRows = entry.value;
      if (rawRows is! List) continue;
      final rows = <Map<String, dynamic>>[];
      for (final e in rawRows) {
        if (e is Map) rows.add(Map<String, dynamic>.from(e));
      }
      tables[entry.key] = rows;
    }

    final attachments = <ParsedAttachment>[];
    for (final row in tables['attachments'] ?? const <Map<String, dynamic>>[]) {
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
      app: parsed['app'] is String ? parsed['app'] as String : null,
      schemaVersion: version,
      exportedAt: parsed['exported_at'] is String
          ? parsed['exported_at'] as String
          : null,
      tables: tables,
      attachments: attachments,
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
    if (payload.app != null && payload.app != appId) {
      return 'File bukan backup dari aplikasi ini.';
    }
    if (payload.schemaVersion < 1) {
      return 'Versi skema tidak valid (file: ${payload.schemaVersion}).';
    }
    return null;
  }

  Future<void> importFromJson(String raw) async {
    final payload = parse(raw);
    final validationError = _validatePayload(payload);
    if (validationError != null) {
      throw FormatException(validationError);
    }

    final db = await _dbHelper.database;
    final dbTables = await _discoverTables(db);
    final payloadTables = payload.tables.keys.toSet();

    final createdFiles = <String>[];
    try {
      if (dbTables.contains('attachments')) {
        final attachmentRows =
            payload.tables['attachments'] ?? const <Map<String, dynamic>>[];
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
      }

      final knownTables = dbTables.where(_tableOrder.contains).toSet();
      final extraDbTables = dbTables.where((t) => !_tableOrder.contains(t)).toSet();
      final targetTables = _orderTables(
        dbTables.where(payloadTables.contains),
      );
      final deleteList = [
        ..._deleteOrder.where(knownTables.contains),
        ..._orderTables(extraDbTables).reversed,
      ];

      await db.transaction((txn) async {
        await txn.execute('PRAGMA defer_foreign_keys = ON');
        for (final t in deleteList) {
          await txn.delete(t);
        }
        for (final t in targetTables) {
          final rows = payload.tables[t]!;
          if (rows.isEmpty) continue;
          final schema = await _tableSchema(txn, t);
          for (final row in rows) {
            await txn.insert(t, _sanitizeRow(row, schema));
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

  Future<Set<String>> _discoverTables(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'android_%'",
    );
    return rows.map((r) => r['name'] as String).toSet();
  }

  /// Tabel dikenal sesuai urutan [order]; tabel lain menyusul alfabetis.
  List<String> _orderTables(Iterable<String> discovered, {List<String>? order}) {
    final set = discovered.toSet();
    final ordered = <String>[];
    for (final t in order ?? _tableOrder) {
      if (set.remove(t)) ordered.add(t);
    }
    ordered.addAll(set.toList()..sort());
    return ordered;
  }

  Future<Map<String, ({String type, bool notNull, bool hasDefault})>>
      _tableSchema(DatabaseExecutor db, String table) async {
    final escaped = table.replaceAll('"', '""');
    final rows = await db.rawQuery('PRAGMA table_info("$escaped")');
    final result = <String, ({String type, bool notNull, bool hasDefault})>{};
    for (final row in rows) {
      final name = row['name'] as String;
      final pk = (row['pk'] as num?)?.toInt() ?? 0;
      final type = ((row['type'] as String?) ?? '').toUpperCase();
      final notNull = ((row['notnull'] as num?)?.toInt() ?? 0) == 1 && pk == 0;
      final hasDefault = row['dflt_value'] != null;
      result[name] = (type: type, notNull: notNull, hasDefault: hasDefault);
    }
    return result;
  }

  Map<String, dynamic> _sanitizeRow(
    Map<String, dynamic> row,
    Map<String, ({String type, bool notNull, bool hasDefault})> schema,
  ) {
    final out = <String, dynamic>{};
    for (final entry in row.entries) {
      if (schema.containsKey(entry.key)) out[entry.key] = entry.value;
    }
    final now = DateTime.now().toIso8601String();
    for (final entry in schema.entries) {
      final col = entry.key;
      final info = entry.value;
      if (!info.notNull || info.hasDefault) continue;
      if (out.containsKey(col) && out[col] != null) continue;
      if (col == 'created_at' || col == 'updated_at') {
        out[col] = now;
      } else if (info.type.contains('INT') ||
          info.type.contains('REAL') ||
          info.type.contains('NUM') ||
          info.type.contains('BOOL')) {
        out[col] = 0;
      } else {
        out[col] = '';
      }
    }
    return out;
  }

  Future<String?> _saveAttachmentFromBase64(String data) async {
    final sep = data.indexOf('|');
    if (sep <= 0 || sep == data.length - 1) return null;
    final encoded = data.substring(0, sep);
    final extension = data.substring(sep + 1);
    try {
      final bytes = base64Decode(encoded);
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
