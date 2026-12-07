import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/route_point.dart';
import '../models/run_record.dart';

/// Local SQLite database storing completed runs and their GPS route points.
class EnmaDatabase {
  EnmaDatabase._();
  static final EnmaDatabase instance = EnmaDatabase._();

  static const _dbName = 'enma_runs.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE runs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            started_at_ms INTEGER NOT NULL,
            ended_at_ms INTEGER NOT NULL,
            distance_meters REAL NOT NULL,
            duration_seconds INTEGER NOT NULL,
            avg_pace_sec_per_km REAL NOT NULL,
            elevation_gain_meters REAL NOT NULL,
            max_elevation_meters REAL NOT NULL,
            steps INTEGER NOT NULL,
            calories INTEGER NOT NULL,
            photo_path TEXT,
            is_imported INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE route_points (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            run_id INTEGER NOT NULL,
            seq INTEGER NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            altitude REAL NOT NULL,
            accuracy REAL NOT NULL,
            speed REAL NOT NULL,
            timestamp_ms INTEGER NOT NULL,
            FOREIGN KEY (run_id) REFERENCES runs(id) ON DELETE CASCADE
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_route_points_run_seq ON route_points(run_id, seq)',
        );
      },
    );
    return _db!;
  }

  Future<RunRecord> insertRun(RunRecord run) async {
    final db = await database;
    return db.transaction((txn) async {
      final runId = await txn.insert('runs', run.toDbMap());
      final batch = txn.batch();
      for (var i = 0; i < run.points.length; i++) {
        batch.insert('route_points', run.points[i].toDbMap(runId, i));
      }
      await batch.commit(noResult: true);
      return run.copyWith(id: runId);
    });
  }

  Future<List<RunRecord>> getAllRuns() async {
    final db = await database;
    final runRows = await db.query(
      'runs',
      orderBy: 'started_at_ms DESC',
    );
    if (runRows.isEmpty) return const [];

    final pointRows = await db.query(
      'route_points',
      orderBy: 'run_id ASC, seq ASC',
    );
    final pointsByRun = <int, List<RoutePoint>>{};
    for (final row in pointRows) {
      final runId = (row['run_id'] as num).toInt();
      pointsByRun
          .putIfAbsent(runId, () => <RoutePoint>[])
          .add(RoutePoint.fromDbMap(row));
    }

    return runRows.map((row) {
      final id = (row['id'] as num).toInt();
      return RunRecord.fromDbMap(
        row,
        points: pointsByRun[id] ?? const [],
      );
    }).toList();
  }

  Future<void> updateRunPhotoPath(int runId, String? photoPath) async {
    final db = await database;
    await db.update(
      'runs',
      {'photo_path': photoPath},
      where: 'id = ?',
      whereArgs: [runId],
    );
  }

  Future<void> deleteRun(int runId) async {
    final db = await database;
    await db.delete(
      'runs',
      where: 'id = ?',
      whereArgs: [runId],
    );
  }
}
