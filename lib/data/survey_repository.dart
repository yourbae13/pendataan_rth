import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'survey_model.dart';

class SurveyRepository {
  static const _table = 'survei_lokal';
  static const _remoteTable = 'survei_rth';

  final SupabaseClient _supabase;
  final _uuid = const Uuid();
  Database? _db;

  SurveyRepository(this._supabase);

  Future<void> initDatabase() async {
    final dbPath = p.join(await getDatabasesPath(), 'pendataan_rth.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_table (
            user_id TEXT NOT NULL,
            id TEXT NOT NULL,
            judul TEXT NOT NULL,
            isi TEXT NOT NULL,
            kondisi TEXT NOT NULL DEFAULT 'sehat',
            tanggal TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            revision INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (user_id, id)
          )
        ''');
      },
    );
  }

  Database get _database => _db!;

  Future<List<SurveyItem>> getLocalItems(String userId) async {
    final rows = await _database.query(
      _table,
      where: 'user_id = ? AND deleted = 0',
      whereArgs: [userId],
      orderBy: 'tanggal DESC, revision DESC',
    );
    return rows.map(SurveyItem.fromSqlite).toList();
  }

  Future<int> countPending(String userId) async {
    final res = await _database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $_table WHERE user_id = ? AND dirty = 1',
      [userId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<SurveyItem> createItem({
    required String userId,
    required String judul,
    required String isi,
    required KondisiTanaman kondisi,
    required String tanggal,
  }) async {
    final item = SurveyItem(
      userId: userId,
      id: _uuid.v4(),
      judul: judul.trim(),
      isi: isi.trim(),
      kondisi: kondisi,
      tanggal: tanggal,
      dirty: true,
      revision: 1,
    );
    await _database.insert(_table, item.toSqlite());
    return item;
  }

  Future<void> updateItem(
    SurveyItem existing, {
    required String judul,
    required String isi,
    required KondisiTanaman kondisi,
    required String tanggal,
  }) async {
    await _database.rawUpdate(
      'UPDATE $_table SET judul = ?, isi = ?, kondisi = ?, tanggal = ?, '
      'dirty = 1, revision = revision + 1 WHERE user_id = ? AND id = ?',
      [
        judul.trim(),
        isi.trim(),
        kondisi.code,
        tanggal,
        existing.userId,
        existing.id,
      ],
    );
  }

  Future<void> softDeleteItem(SurveyItem item) => _setDeleted(item, true);

  Future<void> restoreItem(SurveyItem item) => _setDeleted(item, false);

  Future<void> _setDeleted(SurveyItem item, bool deleted) async {
    await _database.rawUpdate(
      'UPDATE $_table SET deleted = ?, dirty = 1, revision = revision + 1 '
      'WHERE user_id = ? AND id = ?',
      [deleted ? 1 : 0, item.userId, item.id],
    );
  }

  Future<void> sync(String userId) async {
    final dirtyRows = await _database.query(
      _table,
      where: 'user_id = ? AND dirty = 1',
      whereArgs: [userId],
    );
    for (final row in dirtyRows) {
      final item = SurveyItem.fromSqlite(row);
      await _supabase
          .from(_remoteTable)
          .upsert(item.toSupabase(), onConflict: 'user_id,id');
      await _database.update(
        _table,
        {'dirty': 0},
        where: 'user_id = ? AND id = ? AND revision = ?',
        whereArgs: [userId, item.id, item.revision],
      );
    }

    final remote = await _supabase
        .from(_remoteTable)
        .select('user_id, id, judul, isi, kondisi, tanggal, deleted')
        .eq('user_id', userId);

    await _database.transaction((txn) async {
      for (final r in remote) {
        final values = {
          'judul': r['judul'],
          'isi': r['isi'],
          'kondisi': r['kondisi'],
          'tanggal': r['tanggal'],
          'deleted': (r['deleted'] as bool) ? 1 : 0,
          'dirty': 0,
        };
        final existing = await txn.query(
          _table,
          columns: ['dirty'],
          where: 'user_id = ? AND id = ?',
          whereArgs: [userId, r['id']],
        );
        if (existing.isEmpty) {
          await txn.insert(_table, {
            'user_id': userId,
            'id': r['id'],
            ...values,
            'revision': 1,
          });
        } else if ((existing.first['dirty'] as int) == 0) {
          await txn.update(
            _table,
            values,
            where: 'user_id = ? AND id = ? AND dirty = 0',
            whereArgs: [userId, r['id']],
          );
        }
      }
    });
  }
}
