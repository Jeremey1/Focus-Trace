import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/cpt_trial_result.dart';
import '../models/session_record.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'focustrace.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            started_at TEXT NOT NULL,
            test_type TEXT NOT NULL,
            protocol_tag TEXT NOT NULL,
            notes TEXT,
            excluded INTEGER NOT NULL DEFAULT 0,
            nback_start_n INTEGER NOT NULL,
            nback_peak_n INTEGER NOT NULL,
            accuracy_pct REAL NOT NULL,
            omissions INTEGER NOT NULL,
            commissions INTEGER NOT NULL,
            mean_rt_ms REAL NOT NULL,
            rtv_ms REAL NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE nback_blocks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id INTEGER NOT NULL,
            block_index INTEGER NOT NULL,
            n_level INTEGER NOT NULL,
            hits INTEGER NOT NULL,
            targets INTEGER NOT NULL,
            non_targets INTEGER NOT NULL,
            omissions INTEGER NOT NULL,
            commissions INTEGER NOT NULL,
            accuracy_pct REAL NOT NULL,
            mean_rt_ms REAL NOT NULL,
            rtv_ms REAL NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE cpt_trials (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id INTEGER NOT NULL,
            trial_index INTEGER NOT NULL,
            stimulus_letter TEXT NOT NULL,
            is_target INTEGER NOT NULL,
            responded INTEGER NOT NULL,
            reaction_time_ms REAL,
            isi_ms INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute(
            'ALTER TABLE sessions ADD COLUMN excluded INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return _db!;
  }

  Future<int> insertSession(SessionRecord session) async {
    final database = await db;
    return database.insert('sessions', session.toMap()..remove('id'));
  }

  Future<void> insertNBackBlocks(int sessionId, List<NBackBlockResult> blocks) async {
    final database = await db;
    final batch = database.batch();
    for (final block in blocks) {
      batch.insert('nback_blocks', block.toMap(sessionId));
    }
    await batch.commit(noResult: true);
  }

  Future<void> insertCptTrials(List<CptTrialResult> trials) async {
    if (trials.isEmpty) return;
    final database = await db;
    final batch = database.batch();
    for (final trial in trials) {
      batch.insert('cpt_trials', trial.toMap()..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  Future<List<SessionRecord>> loadSessions() async {
    final database = await db;
    final rows = await database.query('sessions', orderBy: 'started_at DESC');
    return rows.map(SessionRecord.fromMap).toList();
  }

  Future<List<NBackBlockResult>> loadNBackBlocks(int sessionId) async {
    final database = await db;
    final rows = await database.query(
      'nback_blocks',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'block_index ASC',
    );
    return rows.map(NBackBlockResult.fromMap).toList();
  }

  Future<List<CptTrialResult>> loadCptTrials(int sessionId) async {
    final database = await db;
    final rows = await database.query(
      'cpt_trials',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'trial_index ASC',
    );
    return rows.map(CptTrialResult.fromMap).toList();
  }

  Future<void> setSessionExcluded(int sessionId, bool excluded) async {
    final database = await db;
    await database.update(
      'sessions',
      {'excluded': excluded ? 1 : 0},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> deleteSession(int sessionId) async {
    final database = await db;
    await database.transaction((txn) async {
      await txn.delete('nback_blocks', where: 'session_id = ?', whereArgs: [sessionId]);
      await txn.delete('cpt_trials', where: 'session_id = ?', whereArgs: [sessionId]);
      await txn.delete('sessions', where: 'id = ?', whereArgs: [sessionId]);
    });
  }

  Future<void> clearAllData() async {
    final database = await db;
    await database.transaction((txn) async {
      await txn.delete('nback_blocks');
      await txn.delete('cpt_trials');
      await txn.delete('sessions');
    });
  }
}
